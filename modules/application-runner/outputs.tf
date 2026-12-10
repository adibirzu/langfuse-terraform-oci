output "status_path" {
  value = "/run/langfuse-application-runner/status"
}

output "instance_id" {
  value     = oci_core_instance.this.id
  sensitive = true
}
