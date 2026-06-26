resource "kubernetes_namespace_v1" "this" {
  metadata { name = var.namespace }
}

resource "random_password" "nextauth" {
  length  = 32
  special = false
}
resource "random_password" "salt" {
  length  = 32
  special = false
}

locals {
  base_values = {
    langfuse = {
      web      = { replicas = var.langfuse_replicas }
      worker   = { replicas = var.worker_replicas }
      nextauth = { url = var.private_ingress_enabled ? "http://langfuse-web.${var.namespace}.svc.cluster.local:3000" : var.langfuse_domain }
    }
    postgresql = { deploy = false }
    redis      = { deploy = false }
    minio      = { deploy = false }
    clickhouse = {
      deploy       = var.clickhouse_mode == "oke"
      replicas     = var.clickhouse_replicas
      persistence  = { size = "${var.clickhouse_storage_gb}Gi" }
      nodeSelector = { workload = "clickhouse" }
    }
    extraEnv = merge({
      TELEMETRY_ENABLED               = "false"
      DATABASE_HOST                   = var.postgres_host
      DATABASE_NAME                   = var.postgres_db_name
      REDIS_HOST                      = var.redis_host
      S3_BUCKET_NAME                  = var.object_bucket_name
      LANGFUSE_S3_EVENT_UPLOAD_BUCKET = var.object_bucket_name
      LANGFUSE_S3_MEDIA_UPLOAD_BUCKET = var.object_bucket_name
    }, var.additional_env)
  }
}

resource "helm_release" "langfuse" {
  name       = "langfuse"
  repository = "https://langfuse.github.io/langfuse-k8s"
  chart      = "langfuse"
  version    = var.helm_chart_version
  namespace  = kubernetes_namespace_v1.this.metadata[0].name
  values     = [yamlencode(local.base_values)]
  set_sensitive = [
    {
      name  = "langfuse.nextauth.secret"
      value = random_password.nextauth.result
    },
    {
      name  = "langfuse.salt"
      value = random_password.salt.result
    }
  ]
}
