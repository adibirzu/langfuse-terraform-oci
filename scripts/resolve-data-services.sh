#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${ORM_VARIABLES_JSON:?set ORM_VARIABLES_JSON to a runtime Terraform variables JSON file}"
: "${ORM_COMPARTMENT_ID:?set ORM_COMPARTMENT_ID from the bound OCI context}"

# A failed OCI lookup is a blocker, not evidence that an in-cluster fallback is
# safe. The Python implementation classifies OCI API errors and only rewrites
# `auto` after it receives concrete numeric capacity values.
exec python3 "$ROOT/scripts/preflight.py" \
  --variables "$ORM_VARIABLES_JSON" \
  --compartment-id "$ORM_COMPARTMENT_ID" \
  --target "${LANGFUSE_DEPLOYMENT_TARGET:-oke}" \
  --resolve-data-services \
  "$@"
