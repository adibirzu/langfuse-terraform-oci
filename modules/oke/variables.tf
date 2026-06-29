variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" {
  type = string
}
variable "availability_domain" { type = string }
variable "kubernetes_version" { type = string }
variable "vcn_id" { type = string }
variable "service_subnet_id" { type = string }
variable "node_pool_subnet_id" { type = string }
variable "nsg_ids" { type = list(string) }
variable "node_pool_shape" { type = string }
variable "node_pool_ocpus" { type = number }
variable "node_pool_memory_gb" { type = number }
variable "node_pool_min" { type = number }
variable "node_pool_max" { type = number }
variable "node_boot_volume_gb" { type = number }
variable "clickhouse_enabled" { type = bool }
variable "langfuse_namespace" { type = string }
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}

variable "node_pool_image_id" {
  type        = string
  default     = ""
  description = "OKE worker image OCID. Leave empty to auto-select the default OKE image."
}
