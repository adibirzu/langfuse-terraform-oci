output "public_url" { value = var.langfuse_domain != "" ? "https://${var.langfuse_domain}" : null }
