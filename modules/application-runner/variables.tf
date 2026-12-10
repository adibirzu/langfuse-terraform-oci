variable "compartment_id" { type = string }
variable "project_name" { type = string }
variable "availability_domain" { type = string }
variable "subnet_id" { type = string }
variable "nsg_ids" { type = list(string) }
variable "cluster_id" { type = string }
variable "region" { type = string }
variable "workload_service_account" { type = string }
variable "assign_public_ip" {
  type = bool
  validation {
    condition     = !var.assign_public_ip
    error_message = "The private application runner must not receive a public IP."
  }
}
variable "freeform_tags" { type = map(string) }
variable "defined_tags" { type = map(string) }
