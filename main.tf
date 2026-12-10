module "network" {
  source                 = "./modules/network"
  create_network         = var.create_network
  compartment_id         = var.compartment_id
  project_name           = var.project_name
  vcn_cidr               = var.vcn_cidr
  oke_subnet_cidr        = var.oke_subnet_cidr
  node_pool_subnet_cidr  = var.node_pool_subnet_cidr
  data_subnet_cidr       = var.data_subnet_cidr
  edge_subnet_cidr       = var.edge_subnet_cidr
  smoke_vm_subnet_cidr   = var.smoke_vm_subnet_cidr
  public_ingress_enabled = var.public_ingress_enabled
  freeform_tags          = local.tags
  defined_tags           = var.defined_tags
}

module "vault" {
  count          = var.postgres_deployment_mode == "managed" ? 1 : 0
  source         = "./modules/vault"
  compartment_id = var.compartment_id
  project_name   = var.project_name
  freeform_tags  = local.tags
  defined_tags   = var.defined_tags
}

module "object_storage" {
  source         = "./modules/object-storage"
  compartment_id = var.compartment_id
  project_name   = var.project_name
  namespace      = var.project_name
  freeform_tags  = local.tags
  defined_tags   = var.defined_tags
}

module "postgres" {
  count          = var.postgres_deployment_mode == "managed" ? 1 : 0
  source         = "./modules/postgres"
  compartment_id = var.compartment_id
  project_name   = var.project_name
  subnet_id      = module.network.data_subnet_id
  nsg_ids        = [module.network.data_nsg_id]
  shape          = var.postgres_shape
  instance_count = var.postgres_instance_count
  storage_gb     = var.postgres_storage_gb
  db_name        = var.postgres_db_name
  vault_id       = one(module.vault[*].vault_id)
  key_id         = one(module.vault[*].key_id)
  freeform_tags  = local.tags
  defined_tags   = var.defined_tags
}

module "cache" {
  count          = var.redis_deployment_mode == "managed" ? 1 : 0
  source         = "./modules/cache"
  compartment_id = var.compartment_id
  project_name   = var.project_name
  subnet_id      = module.network.data_subnet_id
  nsg_ids        = [module.network.data_nsg_id]
  node_count     = var.redis_node_count
  node_memory_gb = var.redis_node_memory_gb
  cluster_mode   = var.redis_cluster_mode
  freeform_tags  = local.tags
  defined_tags   = var.defined_tags
}

module "oke" {
  source              = "./modules/oke"
  compartment_id      = var.compartment_id
  project_name        = var.project_name
  availability_domain = var.node_pool_availability_domain
  kubernetes_version  = var.kubernetes_version
  vcn_id              = module.network.vcn_id
  service_subnet_id   = module.network.oke_subnet_id
  node_pool_subnet_id = module.network.node_pool_subnet_id
  nsg_ids             = [module.network.oke_nsg_id]
  node_pool_shape     = var.node_pool_shape
  node_pool_ocpus     = var.node_pool_ocpus
  node_pool_memory_gb = var.node_pool_memory_gb
  node_pool_min       = var.node_pool_min
  node_pool_max       = var.node_pool_max
  node_boot_volume_gb = var.node_boot_volume_gb
  node_pool_image_id  = var.node_pool_image_id
  clickhouse_enabled  = var.clickhouse_mode == "oke"
  langfuse_namespace  = "langfuse"
  freeform_tags       = local.tags
  defined_tags        = var.defined_tags
}

resource "terraform_data" "private_application_stage" {
  input = {
    deploy = var.deploy_helm_from_terraform
    runner = var.application_stage_runner
    ready  = var.private_application_runner_ready
  }

  lifecycle {
    precondition {
      condition = !var.deploy_helm_from_terraform || (
        var.private_application_runner_ready &&
        contains(["resource_manager_private_endpoint", "in_vcn_operator"], var.application_stage_runner)
      )
      error_message = "deploy_helm_from_terraform requires a verified Resource Manager private endpoint or in-VCN operator path to the private OKE API."
    }
  }
}

module "langfuse" {
  source                   = "./modules/langfuse"
  project_name             = var.project_name
  namespace                = "langfuse"
  deploy                   = var.deploy_helm_from_terraform
  helm_chart_version       = var.helm_chart_version
  langfuse_replicas        = var.langfuse_replicas
  worker_replicas          = var.worker_replicas
  clickhouse_mode          = var.clickhouse_mode
  clickhouse_storage_gb    = var.clickhouse_storage_gb
  clickhouse_replicas      = var.clickhouse_replicas
  private_ingress_enabled  = var.private_ingress_enabled
  langfuse_domain          = var.langfuse_domain
  postgres_deployment_mode = var.postgres_deployment_mode
  postgres_host            = one(module.postgres[*].private_endpoint)
  postgres_password        = one(module.postgres[*].admin_password)
  postgres_db_name         = var.postgres_db_name
  postgres_storage_gb      = var.postgres_storage_gb
  redis_deployment_mode    = var.redis_deployment_mode
  redis_host               = one(module.cache[*].private_endpoint)
  redis_oke_storage_gb     = var.redis_oke_storage_gb
  redis_cluster_mode       = var.redis_cluster_mode
  object_bucket_name       = module.object_storage.bucket_name
  region                   = var.region
  workload_service_account = var.workload_service_account
  additional_env           = var.additional_env

  depends_on = [terraform_data.private_application_stage]
}

module "edge" {
  source               = "./modules/edge"
  count                = var.public_ingress_enabled ? 1 : 0
  compartment_id       = var.compartment_id
  project_name         = var.project_name
  edge_subnet_id       = module.network.edge_subnet_id
  public_allowed_cidrs = var.public_allowed_cidrs
  enable_waf           = var.enable_waf
  enable_oidc          = var.enable_oidc
  langfuse_domain      = var.langfuse_domain
  freeform_tags        = local.tags
  defined_tags         = var.defined_tags
}

module "observability" {
  source               = "./modules/observability"
  compartment_id       = var.compartment_id
  project_name         = var.project_name
  enable_log_analytics = var.enable_log_analytics
  enable_alarms        = var.enable_alarms
  freeform_tags        = local.tags
  defined_tags         = var.defined_tags
}

module "smoke_runner" {
  source         = "./modules/smoke-runner"
  count          = var.enable_smoke_vm ? 1 : 0
  compartment_id = var.compartment_id
  project_name   = var.project_name
  subnet_id      = module.network.smoke_vm_subnet_id
  nsg_ids        = [module.network.smoke_nsg_id]
  freeform_tags  = local.tags
  defined_tags   = var.defined_tags
}

module "application_runner" {
  source                   = "./modules/application-runner"
  count                    = var.enable_application_runner ? 1 : 0
  compartment_id           = var.compartment_id
  project_name             = var.project_name
  availability_domain      = var.node_pool_availability_domain
  subnet_id                = module.network.smoke_vm_subnet_id
  nsg_ids                  = [module.network.smoke_nsg_id]
  cluster_id               = module.oke.cluster_id
  region                   = var.region
  workload_service_account = var.workload_service_account
  assign_public_ip         = false
  freeform_tags            = local.tags
  defined_tags             = var.defined_tags
}

resource "oci_identity_dynamic_group" "application_runner" {
  count          = var.enable_application_runner ? 1 : 0
  compartment_id = var.tenancy_id
  name           = "${substr(var.project_name, 0, 42)}-app-runner"
  description    = "Private Langfuse application runner instance only."
  matching_rule  = "ALL {instance.id = '${module.application_runner[0].instance_id}'}"
}

resource "oci_identity_policy" "application_runner" {
  count          = var.enable_application_runner ? 1 : 0
  compartment_id = var.tenancy_id
  name           = "${substr(var.project_name, 0, 42)}-app-runner-oke"
  description    = "Least-privilege private Langfuse application runner OKE access."
  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.application_runner[0].name} to manage cluster-family in compartment id ${var.compartment_id}",
  ]
}
