resource "random_password" "admin" {
  length  = 32
  special = true
}

resource "oci_vault_secret" "admin_password" {
  compartment_id = var.compartment_id
  vault_id       = var.vault_id
  key_id         = var.key_id
  secret_name    = "${var.project_name}-postgres-admin-password"
  secret_content {
    content_type = "BASE64"
    content      = base64encode(random_password.admin.result)
  }
  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_psql_db_system" "this" {
  compartment_id = var.compartment_id
  display_name   = "${var.project_name}-postgres"
  db_version     = "16"
  shape          = var.shape
  instance_count = var.instance_count
  network_details {
    subnet_id = var.subnet_id
    nsg_ids   = var.nsg_ids
  }
  storage_details {
    system_type           = "OCI_OPTIMIZED_STORAGE"
    availability_domain   = null
    is_regionally_durable = true
  }
  credentials {
    username = "langfuse_admin"
    password_details {
      password_type = "VAULT_SECRET"
      secret_id     = oci_vault_secret.admin_password.id
    }
  }
  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}

data "oci_psql_db_system_connection_detail" "this" {
  db_system_id = oci_psql_db_system.this.id
}
