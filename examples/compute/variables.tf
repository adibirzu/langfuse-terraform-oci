variable "project_name" { type = string }
variable "availability_domain" { type = string }
variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "subnet_id" {
  type      = string
  sensitive = true
}
variable "nsg_ids" {
  type      = list(string)
  sensitive = true
}
variable "image_id" {
  type      = string
  sensitive = true
}
variable "assign_public_ip" {
  type    = bool
  default = false
}
variable "boot_volume_size_in_gbs" {
  type    = number
  default = 100
}
