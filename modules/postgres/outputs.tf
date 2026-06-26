output "private_endpoint" {
  value       = null
  description = "OCI provider v8 does not expose a stable PostgreSQL private endpoint attribute; resolve from db_system_id during post-create DB bootstrap."
}

output "db_system_id" {
  value     = oci_psql_db_system.this.id
  sensitive = true
}

output "admin_secret_id" {
  value     = oci_vault_secret.admin_password.id
  sensitive = true
}
