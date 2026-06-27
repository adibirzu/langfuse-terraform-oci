resource "oci_redis_redis_cluster" "this" {
  compartment_id     = var.compartment_id
  display_name       = "${var.project_name}-redis"
  node_count         = var.node_count
  node_memory_in_gbs = var.node_memory_gb
  software_version   = "REDIS_7_0"
  subnet_id          = var.subnet_id
  nsg_ids            = var.nsg_ids
  cluster_mode       = var.cluster_mode ? "SHARDED" : "NONSHARDED"
  freeform_tags      = var.freeform_tags
  defined_tags       = var.defined_tags
}
