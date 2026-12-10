resource "oci_kms_vault" "this" {
  compartment_id = var.compartment_id
  display_name   = "${var.project_name}-vault"
  vault_type     = "DEFAULT"
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}

# OCI Vault publishes a per-vault management DNS endpoint asynchronously. A
# short wait prevents a freshly-created vault from racing the first KMS key API
# call in Resource Manager.
resource "time_sleep" "management_endpoint_dns" {
  create_duration = "90s"
  depends_on      = [oci_kms_vault.this]
}

resource "oci_kms_key" "this" {
  compartment_id      = var.compartment_id
  display_name        = "${var.project_name}-key"
  management_endpoint = oci_kms_vault.this.management_endpoint
  key_shape {
    algorithm = "AES"
    length    = 32
  }
  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
  depends_on    = [time_sleep.management_endpoint_dns]
}
