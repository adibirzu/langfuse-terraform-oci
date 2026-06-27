variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" { type = string }
variable "availability_domain" { type = string }
variable "subnet_id" { type = string }
variable "nsg_ids" { type = list(string) }
variable "image_id" {
  type      = string
  sensitive = true
}
variable "shape" {
  type    = string
  default = "VM.Standard.E4.Flex"
}
variable "ocpus" {
  type    = number
  default = 4
}
variable "memory_in_gbs" {
  type    = number
  default = 16
}
variable "boot_volume_size_in_gbs" {
  type    = number
  default = 100
}
variable "assign_public_ip" {
  type    = bool
  default = false
}
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
