output "namespace" { value = kubernetes_namespace_v1.this.metadata[0].name }
output "private_url" { value = "http://langfuse-web.${var.namespace}.svc.cluster.local:3000" }
