# Architecture

Langfuse runs on private OKE through the upstream `langfuse/langfuse` Helm chart. PostgreSQL and Redis are independently selectable: `managed` creates OCI Database with PostgreSQL and OCI Cache, while `oke` enables the chart's persistent PostgreSQL and Valkey dependencies in the same private cluster. Managed services remain the default; OKE dependencies are the capacity fallback when a selected compartment or region has no managed-service availability. Object Storage remains external and private through the S3-compatible API. ClickHouse defaults to OKE because OCI has no native managed ClickHouse service.

The Helm chart manages passwords for in-cluster PostgreSQL and Valkey in Kubernetes secrets. No endpoints or credentials are Terraform outputs. Vault/KMS is created only for managed PostgreSQL and is omitted with the in-cluster PostgreSQL fallback. In-cluster Redis is a single persistent Valkey deployment; Redis clustering continues to require OCI Cache or another external Redis deployment.

Lessons from earlier demo deployments shaped the design: avoid public-by-default load balancers, treat MinIO inode pressure as a reason to use Object Storage, cap Langfuse REST API page sizes at 100, and use Z-suffix timestamps for v4 REST date filters.
