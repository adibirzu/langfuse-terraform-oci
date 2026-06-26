#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/dist/langfuse-terraform-oci-orm.zip}"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"
cd "$ROOT"
terraform fmt -check -recursive
./scripts/redact-gate.sh
rsync -a ./ "$STAGE/package/"   --exclude '.git/'   --exclude '.terraform/'   --exclude '.terraform.lock.hcl.bak'   --exclude 'dist/'   --exclude 'orm-package/'   --exclude '*.tfstate'   --exclude '*.tfstate.*'   --exclude '*.tfvars'   --exclude '*.tfvars.json'   --exclude '*.zip'
( cd "$STAGE/package" && zip -qr "$OUT" . )
echo "$OUT"
