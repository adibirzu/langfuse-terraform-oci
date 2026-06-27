# Operations

Health checks include `/api/public/health?failIfDatabaseUnavailable=true`, `/api/public/ready`, worker health, ClickHouse queryability, Object Storage prefix writes for `events/`, `exports/`, and `media/`, and Langfuse REST traces queries with `limit <= 100` and Z-suffix timestamps.
Before an ORM apply with managed data services, check OCI Database with PostgreSQL and OCI Cache availability for the selected compartment and region. When either service has no capacity, set that service's deployment mode to `oke` before creating the plan. Changing a deployment mode replaces that dependency architecture, so create and review a fresh plan rather than modifying an existing stack during apply.

For `oke` data services, include the PostgreSQL and Valkey StatefulSets and their PVCs in readiness and backup checks. PostgreSQL storage uses `postgres_storage_gb`; Valkey storage uses `redis_oke_storage_gb`. Do not use Redis cluster settings with the bundled Valkey instance.
