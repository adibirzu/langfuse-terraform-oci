#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
terraform fmt -check -recursive
./scripts/redact-gate.sh
terraform validate
python3 -m pytest --cov=preflight --cov-fail-under=80 -q tests/test_preflight.py
(
  rg -q 'variable "postgres_deployment_mode"' variables.tf &&
  rg -q 'variable "redis_deployment_mode"' variables.tf &&
  rg -q 'postgres_deployment_mode' schema.yaml &&
  rg -q 'redis_deployment_mode' schema.yaml &&
  rg -q 'count *= var.postgres_deployment_mode' main.tf &&
  rg -q 'count *= var.redis_deployment_mode' main.tf &&
  rg -q 'deploy *= var.postgres_deployment_mode == "oke"' modules/langfuse/main.tf &&
  rg -q 'deploy *= var.redis_deployment_mode == "oke"' modules/langfuse/main.tf
) || {
  echo "data service deployment-mode contract is incomplete" >&2
  exit 1
}
if ! rg -q 'langfuse.nextauth.secret.value' modules/langfuse/main.tf || \
   ! rg -q 'langfuse.salt.value' modules/langfuse/main.tf; then
  echo "Langfuse chart secrets must use the supported .value fields" >&2
  exit 1
fi
(
  rg -q 'resource "random_password" "postgres"' modules/langfuse/main.tf &&
  rg -q 'resource "random_password" "redis"' modules/langfuse/main.tf &&
  rg -q 'postgresql.auth.password' modules/langfuse/main.tf &&
  rg -q 'redis.auth.password' modules/langfuse/main.tf
) || {
  echo "in-cluster data services must receive chart passwords through sensitive settings" >&2
  exit 1
}
if rg -n 'postgres_admin|redis_password|DATABASE_URL|REDIS_URL' outputs.tf; then
  echo "outputs must not expose data service credentials" >&2
  exit 1
fi
(
  rg -Fq 's3 = {' modules/langfuse/main.tf &&
  rg -Fq 'eventUpload = {' modules/langfuse/main.tf &&
  rg -Fq 'batchExport = {' modules/langfuse/main.tf &&
  rg -Fq 'mediaUpload = {' modules/langfuse/main.tf
) || {
  echo "Object Storage upload buckets must use supported chart values" >&2
  exit 1
}
(
  rg -q 'oci_containerengine_cluster_kube_config' providers.tf &&
  ! rg -q 'config_path|config_context' providers.tf &&
  rg -q 'config_file_profile' providers.tf &&
  rg -q 'config_file_profile' examples/compute/main.tf &&
  rg -q 'cluster_region.*= var.region' providers.tf &&
  rg -q 'worker_image_candidates' modules/oke/main.tf &&
  rg -q 'cluster_name.*substr' modules/oke/main.tf &&
  rg -q 'node_pool_names' modules/oke/main.tf
) || {
  echo "OKE providers must use generated token authentication and compatible worker images" >&2
  exit 1
}
(
  rg -q 'node_pool_availability_domain' variables.tf &&
  rg -q 'availability_domain = var.availability_domain' modules/oke/main.tf &&
  rg -q '"availability-domain"' scripts/preflight.py &&
  rg -q '"list"' scripts/preflight.py &&
  rg -q 'node_pool_availability_domain.*report\["availability_domain"\]' scripts/preflight.py &&
  ! rg -q 'availability_domain = "AD-1"' modules/oke/main.tf &&
  rg -q 'node_shape_config' modules/oke/main.tf &&
  rg -q 'oci_core_service_gateway' modules/network/main.tf &&
  rg -q 'oci_core_network_security_group_security_rule' modules/network/main.tf
) || {
  echo "OKE portability and private network controls are incomplete" >&2
  exit 1
}
(
  rg -q 'additionalEnv' modules/langfuse/main.tf &&
  ! rg -q 'extraEnv' modules/langfuse/main.tf &&
  rg -q 'replicaCount' modules/langfuse/main.tf &&
  rg -q 'LANGFUSE_USE_OCI_NATIVE_OBJECT_STORAGE' modules/langfuse/main.tf &&
  rg -q 'oci_psql_db_system_connection_detail' modules/postgres/main.tf
) || {
  echo "Langfuse OCI native storage or managed PostgreSQL integration is incomplete" >&2
  exit 1
}
(
  rg -q 'resolve-data-services' scripts/orm-stack.sh &&
  rg -q 'resolve_data_service_modes' scripts/preflight.py &&
  rg -q 'postgres_deployment_mode.*"auto"' dist/orm-variables.template.json
) || {
  echo "ORM data-service capacity resolver is incomplete" >&2
  exit 1
}
if ! rg -q 'postgres_deployment_mode.*"auto"' dist/orm-variables.template.json || \
   ! rg -q 'redis_deployment_mode.*"auto"' dist/orm-variables.template.json; then
  echo "ORM variables template does not request capacity-based data service resolution" >&2
  exit 1
fi
( cd examples/private && terraform init -backend=false >/dev/null && terraform validate >/dev/null )
( cd examples/public-edge && terraform init -backend=false >/dev/null && terraform validate >/dev/null )
( cd examples/compute && terraform init -backend=false >/dev/null && terraform validate >/dev/null )
(
  rg -q 'module "network"' examples/compute/main.tf &&
  rg -q 'create_network' examples/compute/variables.tf &&
  rg -q 'source *= "oracle/oci"' examples/compute/versions.tf &&
  rg -q 'smoke_egress' modules/network/main.tf &&
  rg -q 'Tenant IAM prerequisites' README.md
) || {
  echo "standalone Compute deployment must provision its private network and bootstrap egress" >&2
  exit 1
}
FORBIDDEN_NAMES="langfuse-""cap|langfuse-public-""edge|oci_context.py use ""cap"
if rg -n "$FORBIDDEN_NAMES" README.md docs scripts examples; then
  echo "hardcoded environment/example name found outside the generic runbook title/path" >&2
  exit 1
fi
PACKAGE="$(./scripts/orm-stack.sh package)"
unzip -Z1 "$PACKAGE" >/tmp/langfuse-orm-zip-list.txt
if rg -n '(^|/)\.terraform/|\.tfstate|\.tfvars|\.zip$' /tmp/langfuse-orm-zip-list.txt; then
  echo "package contains local state, tfvars, provider cache, or nested zip" >&2
  exit 1
fi
if ! rg -n '^schema\.yaml$' /tmp/langfuse-orm-zip-list.txt >/dev/null; then
  echo "package is missing schema.yaml for OCI Resource Manager typed variables" >&2
  exit 1
fi
if ! rg -n '^scripts/resolve-data-services.sh$' /tmp/langfuse-orm-zip-list.txt >/dev/null; then
  echo "package is missing the ORM data-service capacity resolver" >&2
  exit 1
fi
if ! rg -n '^scripts/preflight.py$' /tmp/langfuse-orm-zip-list.txt >/dev/null; then
  echo "package is missing the OCI prerequisite engine" >&2
  exit 1
fi
if rg -n 'private-cap|cap-test-runbook' /tmp/langfuse-orm-zip-list.txt; then
  echo "package contains stale cap-specific paths that are no longer present in the repo" >&2
  exit 1
fi
TEMPLATE="$(./scripts/orm-stack.sh write-vars-template)"
test -f "$TEMPLATE"
ORM_COMPARTMENT_ID='COMPARTMENT_OCID_PLACEHOLDER' ORM_STACK_DISPLAY_NAME="\${PROJECT_NAME}" ORM_VARIABLES_JSON="$TEMPLATE" ./scripts/orm-stack.sh install >/tmp/langfuse-orm-dry-run.txt

ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ./scripts/orm-stack.sh plan >/tmp/langfuse-orm-plan-dry-run.txt
ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ORM_PLAN_JOB_ID='PLAN_JOB_OCID_PLACEHOLDER' ./scripts/orm-stack.sh apply-from-plan >/tmp/langfuse-orm-apply-dry-run.txt
ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ./scripts/orm-stack.sh drift >/tmp/langfuse-orm-drift-dry-run.txt
ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ./scripts/orm-stack.sh destroy >/tmp/langfuse-orm-destroy-dry-run.txt
if rg -n 'ocid1\.|[0-9]{1,3}(\.[0-9]{1,3}){3}' /tmp/langfuse-orm-*-dry-run.txt; then
  echo "dry-run output exposed a sensitive-looking value" >&2
  exit 1
fi
echo "end-to-end-local: ok"
