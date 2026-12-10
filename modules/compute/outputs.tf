output "instance_id" {
  value     = oci_core_instance.langfuse.id
  sensitive = true
}

output "private_ip" {
  value     = oci_core_instance.langfuse.private_ip
  sensitive = true
}
