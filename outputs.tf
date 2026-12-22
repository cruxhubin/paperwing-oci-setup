# SPDX-License-Identifier: AGPL-3.0-only

output "connection_code" {
  description = "Paste this into Paperwing. It holds passwords: treat it like one."
  sensitive   = true
  value = "pw1.${base64encode(jsonencode({
    region                = var.region
    domain                = var.domain
    sender                = var.sender
    smtp_username         = oci_identity_smtp_credential.this.username
    smtp_password         = oci_identity_smtp_credential.this.password
    rate_limit_per_minute = try(tonumber(one(data.oci_limits_limit_values.rate.limit_values).value), null)
    dkim_selector         = oci_email_dkim.this.name
    dkim_cname            = oci_email_dkim.this.cname_record_value
    tenancy_ocid          = var.tenancy_ocid
    user_ocid             = oci_identity_user.this["feedback"].id
    compartment_ocid      = var.compartment_ocid
    log_group_ocid        = oci_logging_log_group.this.id
    fingerprint           = oci_identity_api_key.feedback.fingerprint
    private_key           = tls_private_key.feedback.private_key_pem
  }))}"
  # The code is only useful once the users may do their work.
  depends_on = [oci_identity_policy.this, oci_identity_user_group_membership.this, oci_email_sender.this, oci_logging_log.this]

  precondition {
    condition     = endswith(var.sender, "@${var.domain}")
    error_message = "The From address must be on the sending domain."
  }
}
