# langfuse-terraform-oci

[![Deploy to Oracle Cloud](https://oci-resourcemanager-plugin.plugins.oci.oraclecloud.com/latest/deploy-to-oracle-cloud.svg)](https://cloud.oracle.com/resourcemanager/stacks/create?zipUrl=https://github.com/adibirzu/langfuse-terraform-oci/archive/refs/heads/main.zip)

Standalone Terraform scaffold for a production-oriented Langfuse deployment on OCI. It ports the Langfuse Kubernetes module pattern to OCI services: private OKE, OCI Database with PostgreSQL, OCI Cache, Object Storage, Vault/KMS, private networking, observability, and an opt-in public edge.

Default posture is private-only: no public OKE API endpoint, no public worker IPs, no public Postgres/Redis/Object Storage/ClickHouse/Langfuse endpoint. Public ingress requires explicit CIDR allowlists plus WAF and OIDC guards.

All deployment-specific values are variables. Do not commit OCIDs, regions tied to a real tenancy, IP addresses, HMAC keys, passwords, kubeconfigs, Langfuse keys, or `*.tfvars` files.

## Quick Validation

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
./scripts/redact-gate.sh
./tests/end-to-end-local.sh
```

## Deploy With OCI Resource Manager Stack

Use OCI Resource Manager for shared environments so Terraform state stays in OCI instead of local files.

The button at the top opens OCI Resource Manager with this repository's public `main` branch archive as the stack configuration source. Fill the stack variables in the OCI Console from your runtime context only; do not paste committed `*.tfvars`, secrets, kubeconfigs, HMAC keys, Langfuse keys, private IPs, or raw tenant topology into docs or issues.

When the stack is packaged with `schema.yaml`, OCI Resource Manager injects the selected compartment and region directly into `compartment_id` and `region` on the variables page. `node_pool_image_id` can be left empty because the stack auto-selects the default OKE worker image for the chosen region and Kubernetes version.

1. Bind and preflight the target OCI context from your OCI operations workspace. Export only variables, for example:

```bash
export ORM_COMPARTMENT_ID="$OCI_SKILLS_COMPARTMENT"
export ORM_STACK_DISPLAY_NAME="$PROJECT_NAME"
export ORM_VARIABLES_JSON="$PWD/dist/orm-variables.json"
```

2. Build the ORM package:

```bash
./scripts/orm-stack.sh package
```

3. Create a variables JSON file outside version control. Start from a placeholder template if useful:

```bash
./scripts/orm-stack.sh write-vars-template "$ORM_VARIABLES_JSON"
```

4. Dry-run the stack creation command. The helper redacts sensitive-looking values in printed output:

```bash
./scripts/orm-stack.sh install
```

5. Execute the package-and-stack install only after confirming the bound tenancy and compartment names:

```bash
OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh install
```

6. Create and review a plan job, then apply only from that reviewed plan job:

```bash
export ORM_STACK_ID="$STACK_OCID"
OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh plan
export ORM_PLAN_JOB_ID="$PLAN_JOB_OCID"
./scripts/orm-stack.sh logs
OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh apply-from-plan
```

7. Run drift detection after deployment:

```bash
OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh drift
```

8. Destroy only after a separate confirmation gate:

```bash
ORM_CONFIRM_DESTROY=destroy OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh destroy
```

`ORM_STACK_ID`, `ORM_PLAN_JOB_ID`, and `ORM_JOB_ID` are runtime values. Keep them out of committed files and shared logs.

Local state is only for syntax experiments.
