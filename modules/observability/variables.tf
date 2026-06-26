variable "compartment_id" {
  type      = string
  sensitive = true
}
variable "project_name" {
  type = string
}
variable "enable_log_analytics" { type = bool }
variable "enable_alarms" { type = bool }
variable "freeform_tags" {
  type    = map(string)
  default = {}
}
variable "defined_tags" {
  type    = map(string)
  default = {}
}
