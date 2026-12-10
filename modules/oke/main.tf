data "oci_containerengine_cluster_option" "this" {
  cluster_option_id = "all"
}

data "oci_containerengine_node_pool_option" "this" {
  node_pool_option_id = "all"
  compartment_id      = var.compartment_id
}

locals {
  default_kubernetes_versions = reverse(sort(data.oci_containerengine_cluster_option.this.kubernetes_versions))
  compatible_kubernetes_versions = [
    for version in local.default_kubernetes_versions : version
    if length([
      for source in coalesce(data.oci_containerengine_node_pool_option.this.sources, []) :
      source.image_id
      if length(regexall("-OKE-${replace(version, "v", "")}-", source.source_name)) > 0
      && length(regexall("aarch64|GPU", source.source_name)) == 0
    ]) > 0
  ]
  kubernetes_version = var.kubernetes_version != "" ? var.kubernetes_version : local.compatible_kubernetes_versions[0]
  worker_image_candidates = [
    for source in coalesce(data.oci_containerengine_node_pool_option.this.sources, []) :
    source
    if length(regexall("-OKE-${replace(local.kubernetes_version, "v", "")}-", source.source_name)) > 0
    && length(regexall("aarch64|GPU", source.source_name)) == 0
  ]
  node_pool_image_id = var.node_pool_image_id != "" ? var.node_pool_image_id : local.worker_image_candidates[0].image_id
  cluster_name       = "${substr(var.project_name, 0, 27)}-oke"
  node_pool_names = {
    for name in keys(local.enabled_pools) :
    name => "${substr(var.project_name, 0, 30 - length(name))}-${name}"
  }
}

resource "oci_containerengine_cluster" "this" {
  compartment_id     = var.compartment_id
  kubernetes_version = local.kubernetes_version
  name               = local.cluster_name
  vcn_id             = var.vcn_id
  type               = "ENHANCED_CLUSTER"
  endpoint_config {
    is_public_ip_enabled = false
    subnet_id            = var.service_subnet_id
    nsg_ids              = var.nsg_ids
  }
  options {
    service_lb_subnet_ids = [var.service_subnet_id]
    kubernetes_network_config {
      pods_cidr     = "10.244.0.0/16"
      services_cidr = "10.96.0.0/16"
    }
  }
  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}

# Maps the Langfuse namespace to the workload compartment. A tenancy-scoped IAM
# policy is still required and is deliberately supplied by the tenancy owner.
resource "oci_containerengine_cluster_workload_mapping" "langfuse" {
  cluster_id            = oci_containerengine_cluster.this.id
  namespace             = var.langfuse_namespace
  mapped_compartment_id = var.compartment_id
  freeform_tags         = var.freeform_tags
  defined_tags          = var.defined_tags
}

locals {
  pools = {
    system     = { min = 1, max = 2, label = "system" }
    langfuse   = { min = var.node_pool_min, max = var.node_pool_max, label = "langfuse" }
    clickhouse = { min = 1, max = 2, label = "clickhouse" }
  }
  enabled_pools = {
    for name, pool in local.pools : name => pool
    if name != "clickhouse" || var.clickhouse_enabled
  }
}

resource "oci_containerengine_node_pool" "pool" {
  for_each           = local.enabled_pools
  cluster_id         = oci_containerengine_cluster.this.id
  compartment_id     = var.compartment_id
  kubernetes_version = local.kubernetes_version
  name               = local.node_pool_names[each.key]
  node_shape         = var.node_pool_shape
  node_config_details {
    size = each.value.min
    placement_configs {
      availability_domain = var.availability_domain
      subnet_id           = var.node_pool_subnet_id
    }
    nsg_ids = var.nsg_ids
  }
  node_shape_config {
    ocpus         = var.node_pool_ocpus
    memory_in_gbs = var.node_pool_memory_gb
  }
  node_source_details {
    source_type             = "IMAGE"
    boot_volume_size_in_gbs = var.node_boot_volume_gb
    image_id                = local.node_pool_image_id
  }
  initial_node_labels {
    key   = "workload"
    value = each.value.label
  }
  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}
