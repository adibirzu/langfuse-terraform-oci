variable "project_name" {
  type = string
}
variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "tenancy_id" {
  type        = string
  default     = ""
  sensitive   = true
  description = "Tenancy OCID used only when enable_application_runner=true to create its exact-instance dynamic group and scoped policy."
}
variable "region" {
  type = string
}
variable "oci_config_profile" {
  type        = string
  default     = ""
  description = "Optional local OCI config profile. Leave empty for Resource Manager or non-config authentication."
}
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
variable "create_network" {
  type    = bool
  default = true
}
variable "vcn_cidr" {
  type    = string
  default = "10.42.0.0/16"
}
variable "oke_subnet_cidr" {
  type    = string
  default = "10.42.10.0/24"
}
variable "node_pool_subnet_cidr" {
  type        = string
  default     = "10.42.50.0/24"
  description = "Private subnet dedicated to OKE worker-node placement; it must not be the cluster service subnet."
}
variable "data_subnet_cidr" {
  type    = string
  default = "10.42.20.0/24"
}
variable "edge_subnet_cidr" {
  type    = string
  default = "10.42.30.0/24"
}
variable "smoke_vm_subnet_cidr" {
  type    = string
  default = "10.42.40.0/24"
}
variable "kubernetes_version" {
  type    = string
  default = ""
}
variable "node_pool_shape" {
  type    = string
  default = "VM.Standard.E4.Flex"
}
variable "node_pool_availability_domain" {
  type        = string
  default     = ""
  description = "Availability-domain name selected by preflight for OKE worker nodes."
}
variable "node_pool_ocpus" {
  type    = number
  default = 2
  validation {
    condition     = var.node_pool_ocpus > 0
    error_message = "node_pool_ocpus must be greater than zero."
  }
}
variable "node_pool_memory_gb" {
  type    = number
  default = 16
  validation {
    condition     = var.node_pool_memory_gb > 0
    error_message = "node_pool_memory_gb must be greater than zero."
  }
}
variable "node_pool_min" {
  type    = number
  default = 1
}
variable "node_pool_max" {
  type    = number
  default = 3
}
variable "node_boot_volume_gb" {
  type    = number
  default = 100
}

variable "node_pool_image_id" {
  type        = string
  default     = ""
  description = "OKE worker image OCID. Leave empty to use the default OKE image for the selected region and Kubernetes version."
}
variable "postgres_shape" {
  type    = string
  default = "PostgreSQL.VM.Standard.E4.Flex.2.32GB"
}
variable "postgres_instance_count" {
  type    = number
  default = 1
}
variable "postgres_storage_gb" {
  type    = number
  default = 256
}
variable "postgres_db_name" {
  type    = string
  default = "langfuse"
}
variable "postgres_deployment_mode" {
  type        = string
  default     = "managed"
  description = "Deploy PostgreSQL as an OCI managed service or as a persistent Langfuse Helm subchart on OKE."
  validation {
    condition     = contains(["managed", "oke"], var.postgres_deployment_mode)
    error_message = "postgres_deployment_mode must be managed or oke."
  }
}

variable "redis_node_count" {
  type    = number
  default = 3
}
variable "redis_node_memory_gb" {
  type    = number
  default = 16
}
variable "redis_cluster_mode" {
  type    = bool
  default = false
}
variable "redis_deployment_mode" {
  type        = string
  default     = "managed"
  description = "Deploy Redis as OCI Cache or as a persistent Langfuse Valkey subchart on OKE."
  validation {
    condition     = contains(["managed", "oke"], var.redis_deployment_mode)
    error_message = "redis_deployment_mode must be managed or oke."
  }
}
variable "redis_oke_storage_gb" {
  type        = number
  default     = 32
  description = "Persistent volume size for the in-cluster Valkey deployment."
}
variable "clickhouse_mode" {
  type    = string
  default = "oke"

  validation {
    condition     = contains(["oke", "external"], var.clickhouse_mode)
    error_message = "clickhouse_mode must be oke or external."
  }
}
variable "clickhouse_storage_gb" {
  type    = number
  default = 512
}
variable "clickhouse_replicas" {
  type    = number
  default = 1
}
variable "langfuse_domain" {
  type    = string
  default = ""
}
variable "helm_chart_version" {
  type    = string
  default = "1.5.36"
}
variable "deploy_helm_from_terraform" {
  type        = bool
  default     = false
  description = "Set true only from a network path that can reach the private OKE API."
}
variable "application_stage_runner" {
  type        = string
  default     = "none"
  description = "Verified private execution path for the optional Terraform Helm stage."
  validation {
    condition     = contains(["none", "resource_manager_private_endpoint", "in_vcn_operator"], var.application_stage_runner)
    error_message = "application_stage_runner must be none, resource_manager_private_endpoint, or in_vcn_operator."
  }
}
variable "private_application_runner_ready" {
  type        = bool
  default     = false
  description = "Set true only after the selected private runner can reach the private OKE API."
}
variable "enable_application_runner" {
  type        = bool
  default     = false
  description = "Create the private in-VCN application runner. It has no public IP and requires instance-principal OKE permissions before use."
}
variable "workload_service_account" {
  type        = string
  default     = "langfuse"
  description = "Kubernetes service account that defines the OKE Workload Identity for Langfuse web and worker pods."
}
variable "langfuse_replicas" {
  type    = number
  default = 2
}
variable "worker_replicas" {
  type    = number
  default = 2
}
variable "additional_env" {
  type      = map(string)
  default   = {}
  sensitive = true
}
variable "private_ingress_enabled" {
  type    = bool
  default = true
}
variable "public_ingress_enabled" {
  type    = bool
  default = false
}
variable "public_allowed_cidrs" {
  type    = list(string)
  default = []
}
variable "enable_waf" {
  type    = bool
  default = true
}
variable "enable_oidc" {
  type    = bool
  default = true
}
variable "enable_smoke_vm" {
  type    = bool
  default = true
}
variable "enable_log_analytics" {
  type    = bool
  default = true
}
variable "enable_alarms" {
  type    = bool
  default = true
}
variable "kubeconfig_path" {
  type    = string
  default = null
}
variable "kubeconfig_context" {
  type    = string
  default = null
}

locals {
  tags = merge(var.freeform_tags, { project = var.project_name, managed_by = "terraform", workload = "langfuse" })
}
