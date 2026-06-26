variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" {
  type = string
}
variable "subnet_id" { type = string }
variable "nsg_ids" { type = list(string) }
variable "node_count" { type = number }
variable "node_memory_gb" { type = number }
variable "cluster_mode" { type = bool }
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
