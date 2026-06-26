#!/usr/bin/env bash
set -euo pipefail
NS="${LEGACY_LANGFUSE_NAMESPACE:-langfuse}"
OUT="${1:-legacy-migration-report.md}"
{
  echo "# Legacy Deployment Migration Inventory"
  echo
  echo "Namespace: ${NS}"
  echo
  kubectl get deploy,sts,svc,pvc -n "$NS" 2>/dev/null || true
  echo
  echo "Notes: report is inventory-only. Do not import legacy demo resources blindly; v1 deploys fresh managed OCI services."
} | sed -E 's/ocid1\.[A-Za-z0-9._-]+/<OCID>/g; s/\b([0-9]{1,3}\.){3}[0-9]{1,3}\b/<IP>/g' > "$OUT"
echo "$OUT"
