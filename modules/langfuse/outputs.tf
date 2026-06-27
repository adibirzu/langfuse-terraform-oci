output "namespace" { value = var.namespace }
output "private_url" { value = "http://langfuse-web.${var.namespace}.svc.cluster.local:3000" }
