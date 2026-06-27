variable "project_name" {
  type = string
}

variable "compartment_id" {
  type      = string
  sensitive = true
}

variable "region" {
  type = string
}

variable "oci_config_profile" {
  type        = string
  default     = ""
  description = "Optional local OCI config profile. Leave empty for Resource Manager or non-config authentication."
}

variable "langfuse_domain" {
  type = string
}

variable "public_allowed_cidrs" {
  type = list(string)
}
