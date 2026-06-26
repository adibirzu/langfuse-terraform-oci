output "vault_id" { value = oci_kms_vault.this.id }
output "vault_name" { value = oci_kms_vault.this.display_name }
output "key_id" { value = oci_kms_key.this.id }
