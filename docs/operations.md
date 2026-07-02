# Operations

Health checks include `/api/public/health?failIfDatabaseUnavailable=true`, `/api/public/ready`, worker health, ClickHouse queryability, Object Storage prefix writes for `events/`, `exports/`, and `media/`, and Langfuse REST traces queries with `limit <= 100` and Z-suffix timestamps.
For CLI-managed ORM stacks, generate runtime variables with `postgres_deployment_mode` and `redis_deployment_mode` set to `auto`, then run `scripts/orm-stack.sh resolve-data-services` before the reviewed plan. The resolver writes only concrete deployment modes into that uncommitted runtime file; an explicit `managed` or `oke` choice is never overridden.

Before an ORM apply with managed data services, check OCI Database with PostgreSQL and OCI Cache availability for the selected compartment and region. When either service has no capacity, set that service's deployment mode to `oke` before creating the plan. Changing a deployment mode replaces that dependency architecture, so create and review a fresh plan rather than modifying an existing stack during apply.

For `oke` data services, include the PostgreSQL and Valkey StatefulSets and their PVCs in readiness and backup checks. PostgreSQL storage uses `postgres_storage_gb`; Valkey storage uses `redis_oke_storage_gb`. Do not use Redis cluster settings with the bundled Valkey instance.

## Resource Manager redeploy and teardown contract

Keep one runtime `ORM_VARIABLES_JSON` file outside version control for a stack lifecycle. It is the source of truth for capacity-resolved modes, cluster reuse settings, runner activation, and tenancy-scoped runtime inputs. `scripts/orm-stack.sh` strips only `oci_config_profile` from the uploaded copy because that value is workstation-local; it never edits the original file.

- First deployment: run `install`, then `plan`, review the plan, `apply-from-plan`, and `wait` on each job ID.
- Redeployment after code or variable changes: update the same runtime file, run `update-stack`, then create and review a fresh plan before apply. Never apply a plan created before a variable/source update.
- Cluster reuse: `ensure-oke-stack.sh` exits with `cluster-reused` when a matching active cluster exists. Use it for idempotent orchestration, not as a substitute for state recovery.
- Teardown: use the same stack ID and runtime context, run the explicit `destroy`, then `wait`. If OCI reports an asynchronous dependency conflict, inventory only the uniquely tagged residual resource, reconcile that one dependency, and retry destroy; do not create a replacement stack.

`wait` treats `SUCCEEDED`, `FAILED`, and `CANCELED` as terminal. Tune `ORM_WAIT_SECONDS` and `ORM_WAIT_MAX_ATTEMPTS` for managed-service lifecycle time without changing shell logic.
