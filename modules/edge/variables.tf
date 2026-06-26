variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" {
  type = string
}
variable "edge_subnet_id" { type = string }
variable "public_allowed_cidrs" { type = list(string) }
variable "enable_waf" { type = bool }
variable "enable_oidc" { type = bool }
variable "langfuse_domain" { type = string }
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
