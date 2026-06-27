#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
terraform fmt -check -recursive
./scripts/redact-gate.sh
terraform validate
( cd examples/private && terraform init -backend=false >/dev/null && terraform validate >/dev/null )
( cd examples/public-edge && terraform init -backend=false >/dev/null && terraform validate >/dev/null )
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
if rg -n 'private-cap|cap-test-runbook' /tmp/langfuse-orm-zip-list.txt; then
  echo "package contains stale cap-specific paths that are no longer present in the repo" >&2
  exit 1
fi
TEMPLATE="$(./scripts/orm-stack.sh write-vars-template)"
test -f "$TEMPLATE"
ORM_COMPARTMENT_ID='COMPARTMENT_OCID_PLACEHOLDER' ORM_STACK_DISPLAY_NAME='${PROJECT_NAME}' ORM_VARIABLES_JSON="$TEMPLATE" ./scripts/orm-stack.sh install >/tmp/langfuse-orm-dry-run.txt

ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ./scripts/orm-stack.sh plan >/tmp/langfuse-orm-plan-dry-run.txt
ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ORM_PLAN_JOB_ID='PLAN_JOB_OCID_PLACEHOLDER' ./scripts/orm-stack.sh apply-from-plan >/tmp/langfuse-orm-apply-dry-run.txt
ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ./scripts/orm-stack.sh drift >/tmp/langfuse-orm-drift-dry-run.txt
ORM_STACK_ID='STACK_OCID_PLACEHOLDER' ./scripts/orm-stack.sh destroy >/tmp/langfuse-orm-destroy-dry-run.txt
if rg -n 'ocid1\.|[0-9]{1,3}(\.[0-9]{1,3}){3}' /tmp/langfuse-orm-*-dry-run.txt; then
  echo "dry-run output exposed a sensitive-looking value" >&2
  exit 1
fi
echo "end-to-end-local: ok"
