resource "kubernetes_namespace_v1" "this" {
  count = var.deploy ? 1 : 0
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
      serviceAccount = {
        create = true
        name   = var.workload_service_account
      }
      web      = { replicas = var.langfuse_replicas }
      worker   = { replicas = var.worker_replicas }
      nextauth = { url = var.private_ingress_enabled ? "http://langfuse-web.${var.namespace}.svc.cluster.local:3000" : var.langfuse_domain }
      additionalEnv = concat(
        [
          { name = "LANGFUSE_USE_OCI_NATIVE_OBJECT_STORAGE", value = "true" },
          { name = "LANGFUSE_OCI_AUTH_TYPE", value = "workload_identity" },
          { name = "LANGFUSE_S3_EVENT_UPLOAD_BUCKET", value = var.object_bucket_name },
          { name = "LANGFUSE_S3_MEDIA_UPLOAD_BUCKET", value = var.object_bucket_name },
          { name = "LANGFUSE_S3_BATCH_EXPORT_BUCKET", value = var.object_bucket_name },
          { name = "LANGFUSE_S3_EVENT_UPLOAD_REGION", value = var.region },
        ],
        [for name, value in var.additional_env : { name = name, value = value }],
      )
    }
    postgresql = {
      deploy = var.postgres_deployment_mode == "oke"
      host   = var.postgres_deployment_mode == "managed" ? var.postgres_host : ""
      auth = {
        username = "langfuse_admin"
        database = var.postgres_db_name
      }
      primary = {
        persistence = { size = "${var.postgres_storage_gb}Gi" }
      }
    }
    redis = {
      deploy = var.redis_deployment_mode == "oke"
      host   = var.redis_deployment_mode == "managed" ? var.redis_host : ""
      cluster = {
        enabled = var.redis_deployment_mode == "managed" && var.redis_cluster_mode
        nodes   = var.redis_deployment_mode == "managed" && var.redis_cluster_mode ? ["${var.redis_host}:6379"] : []
      }
      primary = {
        persistence = { size = "${var.redis_oke_storage_gb}Gi" }
      }
    }
    s3 = {
      deploy         = false
      bucket         = var.object_bucket_name
      region         = var.region
      endpoint       = "https://objectstorage.${var.region}.oraclecloud.com"
      forcePathStyle = false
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
      replicaCount = var.clickhouse_replicas
      persistence  = { size = "${var.clickhouse_storage_gb}Gi" }
      nodeSelector = { workload = "clickhouse" }
    }
  }
}

resource "helm_release" "langfuse" {
  count      = var.deploy ? 1 : 0
  name       = "langfuse"
  repository = "https://langfuse.github.io/langfuse-k8s"
  chart      = "langfuse"
  version    = var.helm_chart_version
  namespace  = kubernetes_namespace_v1.this[0].metadata[0].name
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
      ] : [
      {
        name  = "postgresql.auth.password"
        value = var.postgres_password
      }
    ],
    var.redis_deployment_mode == "oke" ? [
      {
        name  = "redis.auth.password"
        value = random_password.redis[0].result
      }
    ] : [],
  )
}
