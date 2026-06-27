output "project_name" { value = var.project_name }
output "oke_cluster_name" { value = module.oke.cluster_name }
output "namespace" { value = module.langfuse.namespace }
output "private_langfuse_url" { value = module.langfuse.private_url }
output "public_url" { value = var.public_ingress_enabled ? one(module.edge[*].public_url) : null }
output "object_storage_bucket_name" { value = module.object_storage.bucket_name }
output "vault_name" { value = one(module.vault[*].vault_name) }
output "smoke_runner_name" { value = var.enable_smoke_vm ? one(module.smoke_runner[*].runner_name) : null }
