data "oci_objectstorage_namespace" "this" { compartment_id = var.compartment_id }

resource "oci_objectstorage_bucket" "this" {
  compartment_id        = var.compartment_id
  namespace             = data.oci_objectstorage_namespace.this.namespace
  name                  = "${var.project_name}-langfuse"
  access_type           = "NoPublicAccess"
  object_events_enabled = true
  storage_tier          = "Standard"
  versioning            = "Enabled"
  freeform_tags         = var.freeform_tags
  defined_tags          = var.defined_tags
}
