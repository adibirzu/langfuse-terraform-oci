#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ACTION="${1:-help}"
PACKAGE_PATH="${ORM_PACKAGE_PATH:-$ROOT/dist/langfuse-terraform-oci-orm.zip}"
VARIABLES_JSON="${ORM_VARIABLES_JSON:-}"
STACK_DISPLAY_NAME="${ORM_STACK_DISPLAY_NAME:-}"
TERRAFORM_VERSION="${ORM_TERRAFORM_VERSION:-1.5.x}"
EXECUTE="${OCI_ORM_EXECUTE:-false}"
ORM_RUNTIME_VARIABLES_JSON=""

redact_line() {
  sed -E 's/ocid1\.[A-Za-z0-9._-]+/<OCID>/g; s/([0-9]{1,3}\.){3}[0-9]{1,3}/<IP>/g; s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/<EMAIL>/g; s/(sk|pk|isk)_[A-Za-z0-9_-]+/<KEY>/g'
}

stack_tags_json() {
  python3 - "$STACK_DISPLAY_NAME" <<'PYJSON'
import json
import sys
print(json.dumps({"project": sys.argv[1]}))
PYJSON
}

require_file() {
  if [[ ! -f "$1" ]]; then
    echo "missing file: $1" >&2
    exit 2
  fi
}

prepare_orm_variables() {
  ORM_RUNTIME_VARIABLES_JSON="$(mktemp "${TMPDIR:-/tmp}/orm-runtime-variables.json.XXXXXX")"
  # Local config profiles belong to the operator's workstation. Resource Manager
  # must use its configured principal, so never upload this local-only setting.
  jq 'del(.oci_config_profile)' "$VARIABLES_JSON" > "$ORM_RUNTIME_VARIABLES_JSON"
}

cleanup_orm_variables() {
  [[ -z "$ORM_RUNTIME_VARIABLES_JSON" ]] || rm -f "$ORM_RUNTIME_VARIABLES_JSON"
}

trap cleanup_orm_variables EXIT

print_mutation_notice() {
  if [[ "$EXECUTE" != "true" ]]; then
    echo "dry-run: set OCI_ORM_EXECUTE=true to run this OCI Resource Manager mutation"
  fi
}

run_or_print() {
  print_mutation_notice
  printf 'command:'
  printf ' %q' "$@" | redact_line
  echo
  if [[ "$EXECUTE" == "true" ]]; then
    "$@" 2>&1 | redact_line
  fi
}

case "$ACTION" in
  package)
    "$ROOT/scripts/package-orm.sh" "$PACKAGE_PATH"
    ;;
  write-vars-template)
    OUT="${2:-$ROOT/dist/orm-variables.template.json}"
    mkdir -p "$(dirname "$OUT")"
    cat > "$OUT" <<'JSON'
{
  "project_name": "${PROJECT_NAME}",
  "compartment_id": "${COMPARTMENT_OCID}",
  "region": "${OCI_REGION}",
  "node_pool_image_id": "${OKE_WORKER_IMAGE_OCID}",
  "node_pool_availability_domain": "",
  "public_ingress_enabled": "false",
  "postgres_deployment_mode": "auto",
  "redis_deployment_mode": "auto",
  "private_ingress_enabled": "true"
}
JSON
    echo "$OUT"
    ;;
  resolve-data-services)
    "$ROOT/scripts/resolve-data-services.sh"
    ;;
  install)
    if [[ "$EXECUTE" == "true" ]]; then
      "$ROOT/scripts/resolve-data-services.sh"
    else
      echo "dry-run: data-service auto resolution runs when OCI_ORM_EXECUTE=true"
    fi
    "$ROOT/scripts/package-orm.sh" "$PACKAGE_PATH" >/dev/null
    "$0" create-stack
    ;;
  create-stack)
    : "${ORM_COMPARTMENT_ID:?set ORM_COMPARTMENT_ID from your bound OCI context}"
    : "${STACK_DISPLAY_NAME:?set ORM_STACK_DISPLAY_NAME}"
    : "${VARIABLES_JSON:?set ORM_VARIABLES_JSON to a JSON file with Terraform variables}"
    require_file "$PACKAGE_PATH"
    require_file "$VARIABLES_JSON"
    prepare_orm_variables
    TAGS_JSON="$(stack_tags_json)"
    run_or_print oci resource-manager stack create       --compartment-id "$ORM_COMPARTMENT_ID"       --display-name "$STACK_DISPLAY_NAME"       --terraform-version "$TERRAFORM_VERSION"       --config-source "$PACKAGE_PATH"       --variables "file://$ORM_RUNTIME_VARIABLES_JSON"       --freeform-tags "$TAGS_JSON"
    ;;
  update-stack)
    : "${ORM_STACK_ID:?set ORM_STACK_ID}"
    : "${VARIABLES_JSON:?set ORM_VARIABLES_JSON to a JSON file with Terraform variables}"
    "$ROOT/scripts/package-orm.sh" "$PACKAGE_PATH" >/dev/null
    require_file "$VARIABLES_JSON"
    prepare_orm_variables
    run_or_print oci resource-manager stack update       --stack-id "$ORM_STACK_ID"       --config-source "$PACKAGE_PATH"       --variables "file://$ORM_RUNTIME_VARIABLES_JSON"       --force
    ;;
  plan)
    : "${ORM_STACK_ID:?set ORM_STACK_ID}"
    run_or_print oci resource-manager job create-plan-job       --stack-id "$ORM_STACK_ID"       --display-name "${ORM_PLAN_DISPLAY_NAME:-terraform-plan}"       --job-operation-details-is-provider-upgrade-required false
    ;;
  apply-from-plan)
    : "${ORM_STACK_ID:?set ORM_STACK_ID}"
    : "${ORM_PLAN_JOB_ID:?set ORM_PLAN_JOB_ID to the reviewed plan job OCID}"
    run_or_print oci resource-manager job create-apply-job       --stack-id "$ORM_STACK_ID"       --display-name "${ORM_APPLY_DISPLAY_NAME:-terraform-apply}"       --execution-plan-strategy FROM_PLAN_JOB_ID       --execution-plan-job-id "$ORM_PLAN_JOB_ID"       --job-operation-details-is-provider-upgrade-required false
    ;;
  drift)
    : "${ORM_STACK_ID:?set ORM_STACK_ID}"
    run_or_print oci resource-manager stack detect-drift       --stack-id "$ORM_STACK_ID"       --is-provider-upgrade-required false
    ;;
  recovery)
    : "${ORM_STACK_ID:?set ORM_STACK_ID}"
    run_or_print oci resource-manager stack get --stack-id "$ORM_STACK_ID"
    run_or_print oci resource-manager job list --stack-id "$ORM_STACK_ID" --all
    run_or_print oci resource-manager stack detect-drift --stack-id "$ORM_STACK_ID" --is-provider-upgrade-required false
    echo "recovery: inspect terminal job and drift results, reconcile state deliberately, then review a fresh plan before retrying"
    ;;
  destroy)
    : "${ORM_STACK_ID:?set ORM_STACK_ID}"
    if [[ "$EXECUTE" == "true" && "${ORM_CONFIRM_DESTROY:-}" != "destroy" ]]; then
      echo "refusing destructive ORM destroy: set ORM_CONFIRM_DESTROY=destroy" >&2
      exit 3
    fi
    run_or_print oci resource-manager job create-destroy-job       --stack-id "$ORM_STACK_ID"       --display-name "${ORM_DESTROY_DISPLAY_NAME:-terraform-destroy}"       --execution-plan-strategy AUTO_APPROVED       --job-operation-details-is-provider-upgrade-required false
    ;;
  wait)
    : "${ORM_JOB_ID:?set ORM_JOB_ID}"
    WAIT_SECONDS="${ORM_WAIT_SECONDS:-15}"
    MAX_ATTEMPTS="${ORM_WAIT_MAX_ATTEMPTS:-80}"
    [[ "$WAIT_SECONDS" =~ ^[1-9][0-9]*$ ]] || { echo "ORM_WAIT_SECONDS must be a positive integer" >&2; exit 2; }
    [[ "$MAX_ATTEMPTS" =~ ^[1-9][0-9]*$ ]] || { echo "ORM_WAIT_MAX_ATTEMPTS must be a positive integer" >&2; exit 2; }
    for _ in $(seq 1 "$MAX_ATTEMPTS"); do
      state="$(oci resource-manager job get --job-id "$ORM_JOB_ID" --query 'data."lifecycle-state"' --raw-output)"
      case "$state" in
        SUCCEEDED|FAILED|CANCELED)
          echo "job-terminal-state=$state"
          [[ "$state" == "SUCCEEDED" ]]
          exit
          ;;
      esac
      echo "job-state=$state"
      sleep "$WAIT_SECONDS"
    done
    echo "job-wait-timeout" >&2
    exit 1
    ;;
  logs)
    : "${ORM_JOB_ID:?set ORM_JOB_ID}"
    oci resource-manager job get-job-logs --job-id "$ORM_JOB_ID" --all | redact_line
    ;;
  help|*)
    cat <<'EOF'
Usage: scripts/orm-stack.sh <action>

Actions:
  package              Build the OCI Resource Manager zip package.
  resolve-data-services Resolve auto data-service modes in ORM_VARIABLES_JSON using OCI capacity.
  write-vars-template  Write a placeholder variables JSON template.
  install              Package and create an ORM stack from runtime variables.
  create-stack         Create an ORM stack from the zip and variables JSON.
  update-stack         Repackage and update an existing stack using the same runtime variables file.
  plan                 Create a plan job for ORM_STACK_ID.
  apply-from-plan      Apply only the reviewed ORM_PLAN_JOB_ID.
  drift                Detect stack drift for ORM_STACK_ID.
  recovery             Inspect stack/job/drift state without mutation; review a fresh plan before retrying.
  destroy              Create a destroy job for ORM_STACK_ID; execute requires ORM_CONFIRM_DESTROY=destroy.
  wait                 Poll ORM_JOB_ID until SUCCEEDED, FAILED, or CANCELED.
  logs                 Fetch redacted ORM_JOB_ID logs.

Mutating actions are dry-run by default. Set OCI_ORM_EXECUTE=true to execute.
Required values are supplied through environment variables, not committed files.
EOF
    ;;
esac
