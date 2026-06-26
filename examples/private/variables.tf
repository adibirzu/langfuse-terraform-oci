variable "project_name" {
  type = string
}

variable "compartment_id" {
  type      = string
  sensitive = true
}

variable "region" {
  type = string
}
