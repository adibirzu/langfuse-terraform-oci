data "oci_identity_availability_domains" "this" {
  compartment_id = var.compartment_id
}

module "langfuse_compute" {
  source                  = "../../modules/compute"
  compartment_id          = var.compartment_id
  project_name            = var.project_name
  availability_domain     = data.oci_identity_availability_domains.this.availability_domains[0].name
  subnet_id               = var.subnet_id
  nsg_ids                 = var.nsg_ids
  image_id                = var.image_id
  assign_public_ip        = var.assign_public_ip
  boot_volume_size_in_gbs = var.boot_volume_size_in_gbs
}
