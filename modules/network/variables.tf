variable "create_network" {
  type = bool
}
variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" {
  type = string
}
variable "vcn_cidr" { type = string }
variable "oke_subnet_cidr" { type = string }
variable "node_pool_subnet_cidr" { type = string }
variable "data_subnet_cidr" { type = string }
variable "edge_subnet_cidr" { type = string }
variable "smoke_vm_subnet_cidr" { type = string }
variable "public_ingress_enabled" { type = bool }
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
