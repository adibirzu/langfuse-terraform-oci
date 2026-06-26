#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PATTERN='ocid1\.(tenancy|compartment|instance|cluster|networksecuritygroup|loadbalancer|subnet|vnic|bootvolume|loganalytics[a-z]+|user)\.oc1\.|\b(130\.61|161\.153|144\.24|129\.153|141\.147|82\.77|109\.166)\.[0-9]+\.[0-9]+\b|fr4zqfimuxtr|aaaadhp5ewo4eaaaaaaaaafs7q|axfo51x8x2ap|axoxdievda5j|id9y6mi8tcky|isk_[a-fA-F0-9]{40}'
if rg -n --hidden -g '!*.tfstate*' -g '!.terraform/**' -g '!*.zip' -g '!scripts/redact-gate.sh' "$PATTERN" "$ROOT"; then
  echo "redact-gate: sensitive OCI/topology value detected" >&2
  exit 1
fi
