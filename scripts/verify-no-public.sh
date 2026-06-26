#!/usr/bin/env bash
set -euo pipefail
PLAN_JSON="${1:-tfplan.json}"
if [[ ! -f "$PLAN_JSON" ]]; then
  echo "usage: $0 tfplan.json" >&2
  exit 2
fi
jq -e '
  [.. | objects | select(.type? == "oci_core_subnet") | .change.after.prohibit_public_ip_on_vnic?] | all(. == true or . == null)
' "$PLAN_JSON" >/dev/null
if jq -e '.. | objects | select(.destination? == "0.0.0.0/0" and (.protocol? == "6" or .protocol? == "all"))' "$PLAN_JSON" >/dev/null; then
  echo "verify-no-public: open ingress-like rule found; review required" >&2
  exit 1
fi
echo "verify-no-public: private defaults verified"
