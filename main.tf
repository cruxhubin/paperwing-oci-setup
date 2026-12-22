# SPDX-License-Identifier: AGPL-3.0-only
# Sets up OCI Email Delivery for one sending domain and prints one code to paste into Paperwing.
# Runs in the sender's own tenancy through OCI Resource Manager (Terraform 1.5).

terraform {
  required_version = ">= 1.2"
  required_providers {
    oci = { source = "oracle/oci", version = ">= 6.0" }
    tls = { source = "hashicorp/tls", version = ">= 4.0" }
  }
}

provider "oci" {
  region = var.region
}

# Users, groups and policies can only be changed in the tenancy's home region.
data "oci_identity_region_subscriptions" "all" {
  tenancy_id = var.tenancy_ocid
}

provider "oci" {
  alias = "home"
  region = one([
    for r in data.oci_identity_region_subscriptions.all.region_subscriptions : r.region_name if r.is_home_region
  ])
}

locals {
  name = "paperwing-${replace(var.domain, ".", "-")}"
  # A policy names the root compartment "tenancy"; every other one goes by its id.
  scope = var.compartment_ocid == var.tenancy_ocid ? "tenancy" : "compartment id ${var.compartment_ocid}"
}

# ---- Sending domain ----

resource "oci_email_email_domain" "this" {
  compartment_id = var.compartment_ocid
  name           = var.domain
}

resource "oci_email_dkim" "this" {
  email_domain_id = oci_email_email_domain.this.id
  # Changing the name replaces the key and the DNS record, so it stays the same on every run.
  name = "paperwing-${var.region}"
}

resource "oci_email_sender" "this" {
  compartment_id = var.compartment_ocid
  email_address  = var.sender
  # An address on a domain is checked against that domain, so the domain comes first.
  depends_on = [oci_email_email_domain.this]
}

# ---- Delivery logs, which carry bounces and complaints ----

resource "oci_logging_log_group" "this" {
  compartment_id = var.compartment_ocid
  display_name   = local.name
  description    = "Email delivery events read by Paperwing"
}

resource "oci_logging_log" "this" {
  for_each           = toset(["outboundaccepted", "outboundrelayed"])
  log_group_id       = oci_logging_log_group.this.id
  display_name       = "${local.name}-${each.key}"
  log_type           = "SERVICE"
  is_enabled         = true
  retention_duration = 30
  configuration {
    compartment_id = var.compartment_ocid
    source {
      category    = each.key
      resource    = oci_email_email_domain.this.id
      service     = "emaildelivery"
      source_type = "OCISERVICE"
    }
  }
}

# ---- A user that can only send, and a user that can only read delivery results ----

resource "oci_identity_user" "this" {
  provider       = oci.home
  for_each       = { smtp = "Sends email for Paperwing", feedback = "Reads bounces and complaints for Paperwing" }
  compartment_id = var.tenancy_ocid
  name           = "${local.name}-${each.key}"
  description    = each.value
  email          = var.contact_email
}

resource "oci_identity_group" "this" {
  provider       = oci.home
  for_each       = oci_identity_user.this
  compartment_id = var.tenancy_ocid
  name           = each.value.name
  description    = each.value.description
}

resource "oci_identity_user_group_membership" "this" {
  provider = oci.home
  for_each = oci_identity_user.this
  user_id  = each.value.id
  group_id = oci_identity_group.this[each.key].id
}

resource "oci_identity_policy" "this" {
  provider       = oci.home
  compartment_id = var.tenancy_ocid
  name           = local.name
  description    = "Lets Paperwing send email and read delivery results"
  statements = [
    "allow group id ${oci_identity_group.this["smtp"].id} to use approved-senders in ${local.scope}",
    "allow group id ${oci_identity_group.this["feedback"].id} to read log-groups in ${local.scope} where target.loggroup.id = '${oci_logging_log_group.this.id}'",
    "allow group id ${oci_identity_group.this["feedback"].id} to read log-content in ${local.scope} where target.loggroup.id = '${oci_logging_log_group.this.id}'",
    # Oracle keeps one suppression list per tenancy.
    "allow group id ${oci_identity_group.this["feedback"].id} to read suppressions in tenancy",
  ]
}

resource "oci_identity_smtp_credential" "this" {
  provider    = oci.home
  user_id     = oci_identity_user.this["smtp"].id
  description = "Paperwing"
}

resource "tls_private_key" "feedback" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "oci_identity_api_key" "feedback" {
  provider  = oci.home
  user_id   = oci_identity_user.this["feedback"].id
  key_value = tls_private_key.feedback.public_key_pem
}

# ---- What this tenancy may send, so Paperwing starts at the right speed ----

data "oci_limits_limit_values" "rate" {
  compartment_id = var.tenancy_ocid
  service_name   = "email-delivery"
  name           = "sendrate"
}
