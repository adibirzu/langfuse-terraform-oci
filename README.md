# Langfuse on OCI

[![Deploy to Oracle Cloud](https://oci-resourcemanager-plugin.plugins.oci.oraclecloud.com/latest/deploy-to-oracle-cloud.svg)](https://cloud.oracle.com/resourcemanager/stacks/create?zipUrl=https://github.com/adibirzu/langfuse-terraform-oci/archive/refs/heads/main.zip)

This repository deploys Langfuse v3 on OCI with a private-by-default OKE
foundation, optional OCI Database with PostgreSQL and OCI Cache, native OCI
Object Storage, Vault-backed database credentials, and a separate Compute
Docker Compose option for non-HA environments.

It is portable across OCI tenancies that pass the required IAM, regional-service,
and quota checks. It never guesses that an authentication or policy error means
"no capacity".

## Choose an installation path

| Path | Use it for | Availability model |
| --- | --- | --- |
| OKE infrastructure | Production and scalable Langfuse | Private OKE, separate application stage |
| Compute Docker Compose | Development, evaluation, or small non-HA deployments | One VM; vertical scaling only |

The [Langfuse Docker Compose guide](https://langfuse.com/self-hosting/deployment/docker-compose)
does not recommend Docker Compose for high availability or horizontal scaling.
Use OKE for those requirements.

## Required tools

- Terraform `>= 1.5`
- OCI CLI authenticated through a runtime profile, instance principal, or Resource Manager
- `jq`, Python 3, and `zip`
- Helm and `kubectl` for the OKE application stage

Do not commit `*.tfvars`, kubeconfigs, OCI identifiers, endpoints, passwords, or
Langfuse keys. The repository's redaction gate runs before packaging.

When using a non-default local OCI CLI profile, pass the same profile explicitly
to Terraform; `OCI_CLI_PROFILE` configures the CLI but not the Terraform OCI
provider:

```bash
export OCI_CLI_PROFILE="<PROFILE>"
export TF_VAR_oci_config_profile="$OCI_CLI_PROFILE"
```

## Start every installation with preflight

Create a variables file outside version control, then bind the target OCI context
in your terminal or CI environment:

```bash
export ORM_COMPARTMENT_ID="$OCI_SKILLS_COMPARTMENT"
export ORM_VARIABLES_JSON="$PWD/dist/orm-variables.json"
export ORM_STACK_DISPLAY_NAME="$PROJECT_NAME"

./scripts/orm-stack.sh write-vars-template "$ORM_VARIABLES_JSON"
./scripts/preflight.sh
```

Preflight is read-only. It proves OCI identity access, checks OKE cluster quota,
and checks PostgreSQL and Cache capacity when either data-service mode is `auto`.
It writes no OCI resource and prints no identifier. An `auto` mode becomes
`managed` only after OCI returned sufficient numeric capacity; otherwise it becomes
`oke`. Permission, region, and API errors stop the install.

## Tenant IAM prerequisites

The deployment principal needs create and delete access in the target compartment;
read access alone is not sufficient. Substitute your approved deployment group or
dynamic group and compartment name in this baseline, then apply the narrowest
policy that fits your tenancy's network ownership model:

```text
Allow group <DEPLOYERS> to manage virtual-network-family in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage instance-family in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage volume-family in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage cluster-family in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage network-load-balancers in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage object-family in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage vaults in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage keys in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage secret-family in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage postgres-db-systems in compartment <COMPARTMENT>
Allow group <DEPLOYERS> to manage redis-family in compartment <COMPARTMENT>
```

For a Compute-only deployment, the first three statements are the relevant
baseline. For OKE, add the cluster and load-balancer statements. Managed
PostgreSQL and OCI Cache need the last two service-specific statements; omit them
when their deployment modes are `oke`. The tenancy owner must separately grant
the Langfuse OKE workload identity only the Object Storage permissions it needs
for the project bucket. See Oracle's [OKE policy example](https://docs.oracle.com/en-us/iaas/compute-cloud-at-customer/cmn/oke/create-an-oke-user-group.htm),
[OCI Cache policy guide](https://docs.oracle.com/en-us/iaas/Content/ocicache/permissions.htm),
and [PostgreSQL policy guide](https://docs.oracle.com/en-us/iaas/Content/postgresql/policies.htm).

For the current target, choose concrete modes before the reviewed plan:

```json
{
  "postgres_deployment_mode": "auto",
  "redis_deployment_mode": "auto",
  "node_pool_ocpus": 2,
  "node_pool_memory_gb": 16
}
```

## OKE deployment

1. Run preflight and inspect its result.
2. Package and create the Resource Manager stack.
3. Create a plan job, review its logs, and apply only from that plan.
4. From an in-VCN operator, or a configured OCI Resource Manager private
   endpoint path, set `deploy_helm_from_terraform=true` and run a new reviewed
   plan/apply to install the Helm application.
5. Run health and readiness checks from a network path that can reach the private service.

```bash
./scripts/orm-stack.sh package
OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh install

export ORM_STACK_ID='<RUNTIME_STACK_ID>'
OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh plan
export ORM_PLAN_JOB_ID='<REVIEWED_PLAN_JOB_ID>'
OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh apply-from-plan
```

A private OKE API cannot be reached from an arbitrary Resource Manager job. OCI
Resource Manager private endpoints provide the required private-resource path;
create and validate that endpoint before running the application stage. See
[OCI private endpoints](https://docs.oracle.com/iaas/Content/ResourceManager/Tasks/private-endpoints.htm).

Preflight discovers a real availability-domain name and writes it into the
runtime variables. The OKE module uses explicit Flex OCPU and memory settings,
creates a service gateway for OCI services, and restricts data-tier ingress to
the OKE subnet.

The infrastructure stage deliberately defaults `deploy_helm_from_terraform` to
`false`; that prevents Resource Manager from attempting to reach a private
Kubernetes API before a private access path exists.

## Langfuse data services

- PostgreSQL: `managed` creates OCI Database with PostgreSQL; `oke` uses the
  chart's persistent PostgreSQL dependency.
- Redis/Valkey: `managed` creates OCI Cache; `oke` uses the chart's persistent
  Valkey dependency. Sharded Cache mode enables the Langfuse Redis cluster
  configuration.
- ClickHouse: `oke` is the default. Use `external` only when you supply an
  external ClickHouse configuration through secure runtime values.
- Object Storage: Langfuse is configured for its native OCI Object Storage
  implementation. On OKE it requires OCI Workload Identity and a least-privilege
  bucket policy; on Compute it requires an Instance Principal policy. Do not use
  HMAC access keys for these paths.

Langfuse documents OCI native storage and its supported authentication methods
[here](https://langfuse.com/self-hosting/deployment/infrastructure/blobstorage).

## Compute Docker Compose

The [compute example](examples/compute) launches a single OCI instance and uses
cloud-init to install Docker, clone the upstream Langfuse repository, generate
local secrets with mode `0600`, and start Docker Compose. By default it creates
a private VCN, NAT egress, private subnet, and least-privilege egress NSG before
launching the VM. Set `create_network=false` only when supplying an existing
private `subnet_id` and `nsg_ids`. It requires an Ubuntu image and an
availability domain. It is intended for development or small deployments;
establish a backup and patching process before using it with important data.

## Validate before review or release

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
./scripts/redact-gate.sh
./tests/end-to-end-local.sh
```

The local end-to-end suite validates all Terraform roots, packages an OCI Resource
Manager archive, exercises all dry-run ORM commands, validates the Compute example,
and runs the preflight unit/integration coverage suite.

## Operations and troubleshooting

- `LimitExceeded`: request a service-limit increase, choose a different region,
  or select the verified `oke` fallback before creating a new plan.
- `NotAuthorizedOrNotFound`: verify policy, compartment, and region in that order;
  do not treat it as capacity exhaustion.
- OKE version errors: leave `kubernetes_version` empty to select a current
  compatible version and image.
- Private cluster Helm failures: use an in-VCN operator or Resource Manager
  private endpoint; do not expose the OKE API simply to complete a deployment.
- Vault management-endpoint DNS propagation: retry only after the vault reaches
  its ready state; do not create duplicate vaults or keys.

Destroying a stack is destructive and requires an explicit gate:

```bash
ORM_CONFIRM_DESTROY=destroy OCI_ORM_EXECUTE=true ./scripts/orm-stack.sh destroy
```
