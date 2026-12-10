output "private_endpoint" {
  value       = data.oci_psql_db_system_connection_detail.this.primary_db_endpoint[0].fqdn
  sensitive   = true
  description = "Private PostgreSQL endpoint resolved after the DB system becomes available."
}

output "admin_password" {
  value     = random_password.admin.result
  sensitive = true
}

output "db_system_id" {
  value     = oci_psql_db_system.this.id
  sensitive = true
}

output "admin_secret_id" {
  value     = oci_vault_secret.admin_password.id
  sensitive = true
}
