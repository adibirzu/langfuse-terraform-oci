variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" {
  type = string
}
variable "subnet_id" { type = string }
variable "nsg_ids" { type = list(string) }
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
