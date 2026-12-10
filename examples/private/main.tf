module "langfuse_oci" {
  source             = "../.."
  project_name       = var.project_name
  compartment_id     = var.compartment_id
  region             = var.region
  oci_config_profile = var.oci_config_profile

  private_ingress_enabled = true
  public_ingress_enabled  = false
  enable_smoke_vm         = true
}
