# OCI Resource Manager Test Runbook

Use variables for every environment-specific value. The example names below are shell variable names, not committed values.

1. Bind the target OCI context in the operations workspace:
   `eval "$(scripts/oci_context.py use "$PROJECT_CONTEXT")"`.
2. Run `./scripts/oci_preflight.sh -c "$OCI_SKILLS_COMPARTMENT"` and verify tenancy and compartment names.
3. Run `./scripts/oci_project.sh status`.
4. Export `ORM_COMPARTMENT_ID`, `ORM_STACK_DISPLAY_NAME`, and `ORM_VARIABLES_JSON` from runtime values.
5. Dry-run install with `./scripts/orm-stack.sh install`.
6. Create the stack with `OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh install`.
7. Create a plan job with `OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh plan`, review logs with `./scripts/orm-stack.sh logs`, and apply only with `apply-from-plan` after setting `ORM_PLAN_JOB_ID`.
8. For private deployments, verify no public resources from the reviewed plan JSON with `scripts/verify-no-public.sh` before apply.
9. After apply, run `scripts/smoke-private.sh` from inside the VCN/OKE path.
10. Run Resource Manager drift detection with `OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh drift` and then `oci_project.sh status`.
11. Destroy only after explicit confirmation: `ORM_CONFIRM_DESTROY=destroy OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh destroy`.
