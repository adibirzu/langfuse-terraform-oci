variable "project_name" {
  type = string
}
variable "namespace" { type = string }
variable "helm_chart_version" { type = string }
variable "langfuse_replicas" { type = number }
variable "worker_replicas" { type = number }
variable "clickhouse_mode" { type = string }
variable "clickhouse_storage_gb" { type = number }
variable "clickhouse_replicas" { type = number }
variable "private_ingress_enabled" { type = bool }
variable "langfuse_domain" { type = string }
variable "postgres_host" { type = string }
variable "postgres_db_name" { type = string }
variable "redis_host" { type = string }
variable "object_bucket_name" { type = string }
variable "additional_env" {
  type      = map(string)
  default   = {}
  sensitive = true
}
