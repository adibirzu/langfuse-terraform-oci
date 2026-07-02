# OCI Resource Manager Test Runbook

Use variables for every environment-specific value. The example names below are shell variable names, not committed values.

1. Bind the target OCI context in the operations workspace:
   `eval "$(scripts/oci_context.py use "$PROJECT_CONTEXT")"`.
2. Run `./scripts/oci_preflight.sh -c "$OCI_SKILLS_COMPARTMENT"` and verify tenancy and compartment names.
3. Run `./scripts/oci_project.sh status`.
4. Export `ORM_COMPARTMENT_ID`, `ORM_STACK_DISPLAY_NAME`, and `ORM_VARIABLES_JSON` from runtime values.
5. Preserve this one uncommitted runtime variables file for the stack's entire lifecycle. Update values in place only before a new reviewed plan; use the same file for `update-stack`, plans, applies, and destroy/recovery context.
6. Dry-run install with `./scripts/ensure-oke-stack.sh`. It reuses a matching active private OKE cluster and invokes the normal install path only when no active cluster is discovered.
7. Create the infrastructure stack with `OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh install`, then capture the created job ID and use `ORM_JOB_ID=<JOB_ID> ./scripts/orm-stack.sh wait`. The wait command exits immediately for `SUCCEEDED`, `FAILED`, or `CANCELED`; it never waits only for success.
8. When source code or runtime values change, run `OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh update-stack`, create a fresh plan, review it, and apply only with `apply-from-plan` after setting `ORM_PLAN_JOB_ID`.
9. Create a plan job with `OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh plan`, review logs with `./scripts/orm-stack.sh logs`, and apply only with `apply-from-plan` after setting `ORM_PLAN_JOB_ID`.
10. For private deployments, verify no public resources from the reviewed plan JSON with `scripts/verify-no-public.sh` before apply.
11. After apply, run `scripts/smoke-private.sh` from inside the VCN/OKE path.
12. Run Resource Manager drift detection with `OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh drift` and then `oci_project.sh status`.
13. Destroy only after explicit confirmation: `ORM_CONFIRM_DESTROY=destroy OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh destroy`, then use the returned job ID with `wait`. Do not change the runtime variables file while a destroy job is in progress.
