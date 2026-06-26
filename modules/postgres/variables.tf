variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" {
  type = string
}
variable "subnet_id" { type = string }
variable "nsg_ids" { type = list(string) }
variable "shape" { type = string }
variable "instance_count" { type = number }
variable "storage_gb" { type = number }
variable "db_name" { type = string }
variable "vault_id" { type = string }
variable "key_id" { type = string }
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
