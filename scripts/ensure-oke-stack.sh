#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${ORM_VARIABLES_JSON:?set ORM_VARIABLES_JSON to an uncommitted runtime variables JSON file}"
: "${ORM_COMPARTMENT_ID:?set ORM_COMPARTMENT_ID to the target compartment}"

project_name="$(jq -r '.project_name' "$ORM_VARIABLES_JSON")"
cluster_name="${project_name}-oke"
profile_args=()
if [[ -n "${OCI_CLI_PROFILE:-}" ]]; then
  profile_args=(--profile "$OCI_CLI_PROFILE")
fi

active_cluster_id="$({
  oci "${profile_args[@]}" ce cluster list \
    --compartment-id "$ORM_COMPARTMENT_ID" --all --output json |
    jq -r --arg name "$cluster_name" '.data[] | select(.name == $name and ."lifecycle-state" == "ACTIVE") | .id' |
    head -1
} || true)"

if [[ -n "$active_cluster_id" ]]; then
  echo "cluster-reused"
  exit 0
fi

exec "$ROOT/scripts/orm-stack.sh" install
