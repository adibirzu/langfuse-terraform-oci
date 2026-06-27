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

resource "random_password" "postgres" {
  count   = var.postgres_deployment_mode == "oke" ? 1 : 0
  length  = 32
  special = false
}

resource "random_password" "redis" {
  count   = var.redis_deployment_mode == "oke" ? 1 : 0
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
    postgresql = {
      deploy = var.postgres_deployment_mode == "oke"
      host   = var.postgres_deployment_mode == "managed" ? var.postgres_host : ""
      auth = {
        database = var.postgres_db_name
      }
      primary = {
        persistence = { size = "${var.postgres_storage_gb}Gi" }
      }
    }
    redis = {
      deploy = var.redis_deployment_mode == "oke"
      host   = var.redis_deployment_mode == "managed" ? var.redis_host : ""
      primary = {
        persistence = { size = "${var.redis_oke_storage_gb}Gi" }
      }
    }
    s3 = {
      deploy = false
      bucket = var.object_bucket_name
      eventUpload = {
        bucket = var.object_bucket_name
        prefix = "events/"
      }
      batchExport = {
        bucket = var.object_bucket_name
        prefix = "exports/"
      }
      mediaUpload = {
        bucket = var.object_bucket_name
        prefix = "media/"
      }
    }
    clickhouse = {
      deploy       = var.clickhouse_mode == "oke"
      replicas     = var.clickhouse_replicas
      persistence  = { size = "${var.clickhouse_storage_gb}Gi" }
      nodeSelector = { workload = "clickhouse" }
    }
    extraEnv = merge({
      TELEMETRY_ENABLED               = "false"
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
  set_sensitive = concat(
    [
      {
        name  = "langfuse.nextauth.secret.value"
        value = random_password.nextauth.result
      },
      {
        name  = "langfuse.salt.value"
        value = random_password.salt.result
      }
    ],
    var.postgres_deployment_mode == "oke" ? [
      {
        name  = "postgresql.auth.password"
        value = random_password.postgres[0].result
      }
    ] : [],
    var.redis_deployment_mode == "oke" ? [
      {
        name  = "redis.auth.password"
        value = random_password.redis[0].result
      }
    ] : [],
  )
}
