module "langfuse_oci" {
  source             = "../.."
  project_name       = var.project_name
  compartment_id     = var.compartment_id
  region             = var.region
  oci_config_profile = var.oci_config_profile

  langfuse_domain        = var.langfuse_domain
  public_ingress_enabled = true
  public_allowed_cidrs   = var.public_allowed_cidrs
  enable_waf             = true
  enable_oidc            = true
}
