variable "project_name" {
  type = string
}
variable "namespace" { type = string }
variable "deploy" {
  type        = bool
  description = "Install Kubernetes resources and Helm release. Keep false for the infrastructure Resource Manager stage."
}
variable "helm_chart_version" { type = string }
variable "langfuse_replicas" { type = number }
variable "worker_replicas" { type = number }
variable "clickhouse_mode" { type = string }
variable "clickhouse_storage_gb" { type = number }
variable "clickhouse_replicas" { type = number }
variable "private_ingress_enabled" { type = bool }
variable "langfuse_domain" { type = string }
variable "postgres_deployment_mode" { type = string }
variable "postgres_host" { type = string }
variable "postgres_db_name" { type = string }
variable "postgres_storage_gb" { type = number }
variable "redis_deployment_mode" { type = string }
variable "redis_host" { type = string }
variable "redis_oke_storage_gb" { type = number }
variable "object_bucket_name" { type = string }
variable "region" { type = string }
variable "workload_service_account" {
  type        = string
  description = "Service account used by all Langfuse pods for OKE Workload Identity."
  validation {
    condition     = length(var.workload_service_account) <= 63 && length(regexall("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.workload_service_account)) == 1
    error_message = "workload_service_account must be a DNS-1123 label."
  }
}
variable "postgres_password" {
  type      = string
  sensitive = true
}
variable "redis_cluster_mode" { type = bool }
variable "additional_env" {
  type      = map(string)
  default   = {}
  sensitive = true
}
