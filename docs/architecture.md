# Architecture

Langfuse runs on private OKE through the upstream `langfuse/langfuse` Helm chart. Production dependencies are OCI managed services where available: OCI Database with PostgreSQL, OCI Cache for Redis, Object Storage through S3-compatible settings, and Vault/KMS for secret material. ClickHouse defaults to OKE on a dedicated stateful node pool because OCI has no native managed ClickHouse service.

Lessons from earlier demo deployments shaped the design: avoid in-cluster Postgres, avoid public-by-default load balancers, treat MinIO inode pressure as a reason to use Object Storage, cap Langfuse REST API page sizes at 100, and use Z-suffix timestamps for v4 REST date filters.
