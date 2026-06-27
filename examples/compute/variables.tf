variable "project_name" { type = string }
variable "availability_domain" { type = string }
variable "create_network" {
  type        = bool
  default     = true
  description = "Create a private VCN, NAT egress, subnet, and NSG for the Compute deployment."
}
variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "subnet_id" {
  type        = string
  default     = null
  sensitive   = true
  description = "Existing private subnet ID. Required only when create_network is false."
}
variable "nsg_ids" {
  type        = list(string)
  default     = null
  sensitive   = true
  description = "Existing NSG IDs. Required only when create_network is false."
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
variable "vcn_cidr" {
  type    = string
  default = "10.252.0.0/16"
}
variable "oke_subnet_cidr" {
  type    = string
  default = "10.252.10.0/24"
}
variable "data_subnet_cidr" {
  type    = string
  default = "10.252.20.0/24"
}
variable "edge_subnet_cidr" {
  type    = string
  default = "10.252.30.0/24"
}
variable "smoke_vm_subnet_cidr" {
  type    = string
  default = "10.252.40.0/24"
}
