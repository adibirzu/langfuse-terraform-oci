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

variable "langfuse_domain" {
  type = string
}

variable "public_allowed_cidrs" {
  type = list(string)
}
