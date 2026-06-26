#!/usr/bin/env bash
set -euo pipefail
PROJECT="${1:-${PROJECT_CONTEXT:-}}"
if [[ -z "$PROJECT" ]]; then
  echo "usage: PROJECT_CONTEXT=<context> $0 or $0 <context>" >&2
  exit 2
fi
if [[ -x scripts/oci_context.py && -x scripts/oci_preflight.sh ]]; then
  eval "$(scripts/oci_context.py use "$PROJECT")"
  ./scripts/oci_preflight.sh -c "$OCI_SKILLS_COMPARTMENT"
  ./scripts/oci_project.sh status
else
  echo "Run from your OCI operations workspace or copy this repository's package into OCI Resource Manager after binding the requested project context."
fi
