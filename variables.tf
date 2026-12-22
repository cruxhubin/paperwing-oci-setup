# SPDX-License-Identifier: AGPL-3.0-only

variable "tenancy_ocid" {
  type = string
}

variable "region" {
  type = string
}

variable "compartment_ocid" {
  type = string
}

variable "domain" {
  type        = string
  description = "The domain you send email from, such as mail.example.com"
  validation {
    condition     = can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z]([a-z0-9-]{0,61}[a-z0-9])$", var.domain)) && length(var.domain) <= 80
    error_message = "Enter a domain in lower case, such as mail.example.com."
  }
}

variable "sender" {
  type        = string
  description = "The From address, such as hello@mail.example.com"
  validation {
    condition     = can(regex("^[A-Za-z0-9._%+-]+@[a-z0-9.-]+$", var.sender))
    error_message = "Enter one email address on your sending domain."
  }
}

variable "contact_email" {
  type        = string
  description = "Oracle sends notices about the two new users here"
}
