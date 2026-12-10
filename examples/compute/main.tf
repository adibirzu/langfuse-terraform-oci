provider "oci" {
  config_file_profile = var.oci_config_profile != "" ? var.oci_config_profile : null
}

module "network" {
  count                  = var.create_network ? 1 : 0
  source                 = "../../modules/network"
  create_network         = true
  compartment_id         = var.compartment_id
  project_name           = var.project_name
  vcn_cidr               = var.vcn_cidr
  oke_subnet_cidr        = var.oke_subnet_cidr
  node_pool_subnet_cidr  = var.node_pool_subnet_cidr
  data_subnet_cidr       = var.data_subnet_cidr
  edge_subnet_cidr       = var.edge_subnet_cidr
  smoke_vm_subnet_cidr   = var.smoke_vm_subnet_cidr
  public_ingress_enabled = false
}

locals {
  subnet_id = var.create_network ? module.network[0].smoke_vm_subnet_id : var.subnet_id
  nsg_ids   = var.create_network ? [module.network[0].smoke_nsg_id] : var.nsg_ids
}

module "langfuse_compute" {
  source                  = "../../modules/compute"
  compartment_id          = var.compartment_id
  project_name            = var.project_name
  availability_domain     = var.availability_domain
  subnet_id               = local.subnet_id
  nsg_ids                 = local.nsg_ids
  image_id                = var.image_id
  assign_public_ip        = var.assign_public_ip
  boot_volume_size_in_gbs = var.boot_volume_size_in_gbs
}
