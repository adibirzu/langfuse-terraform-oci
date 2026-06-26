#!/usr/bin/env bash
set -euo pipefail
BASE_URL="${LANGFUSE_HOST:-http://langfuse-web.langfuse.svc.cluster.local:3000}"
curl -fsS "$BASE_URL/api/public/health?failIfDatabaseUnavailable=true" >/dev/null
curl -fsS "$BASE_URL/api/public/ready" >/dev/null
python3 - <<'PY'
from datetime import datetime, timezone, timedelta
print((datetime.now(timezone.utc) - timedelta(minutes=5)).strftime('%Y-%m-%dT%H:%M:%S.%fZ'))
PY
limit="${LANGFUSE_TRACE_LIMIT:-100}"
if [ "$limit" -gt 100 ]; then
  echo "Langfuse trace limit must be <=100" >&2
  exit 1
fi
echo "smoke-private: health endpoints reachable; run SDK trace with Vault-provided keys from inside the VCN"
