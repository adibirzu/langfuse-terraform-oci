#!/usr/bin/env bash
set -euo pipefail
VARIABLES_JSON="${ORM_VARIABLES_JSON:?set ORM_VARIABLES_JSON to a runtime Terraform variables JSON file}"
COMPARTMENT_ID="${ORM_COMPARTMENT_ID:?set ORM_COMPARTMENT_ID from the bound OCI context}"
OCI_BIN="${OCI_BIN:-oci}"
if [[ ! -f "$VARIABLES_JSON" ]]; then
  echo "missing variables JSON: $VARIABLES_JSON" >&2
  exit 2
fi
limit_available() {
  local service="$1"
  local limit="$2"
  local response
  local available
  response="$("$OCI_BIN" limits resource-availability get --service-name "$service" --limit-name "$limit" --compartment-id "$COMPARTMENT_ID" --query 'data.available' --raw-output 2>/dev/null || true)"
  available="$(printf '%s' "$response" | tr -d '[:space:]')"
  if [[ "$available" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    printf '%s' "$available"
    return 0
  fi
  return 1
}
capacity_at_least() {
  awk -v available="$1" -v required="$2" 'BEGIN { exit !(available >= required) }'
}
json_number() {
  jq -er "$1 // $2 | tonumber" "$VARIABLES_JSON"
}
postgres_mode="$(jq -er '.postgres_deployment_mode // "auto"' "$VARIABLES_JSON")"
redis_mode="$(jq -er '.redis_deployment_mode // "auto"' "$VARIABLES_JSON")"
redis_nodes="$(json_number '.redis_node_count' '3')"
redis_memory="$(json_number '.redis_node_memory_gb' '16')"
case "$postgres_mode" in
  auto)
    if postgres_available="$(limit_available postgresql dbsystem-count)" && capacity_at_least "$postgres_available" 1; then
      postgres_mode="managed"
    else
      postgres_mode="oke"
    fi
    ;;
  managed|oke) ;;
  *) echo "invalid postgres_deployment_mode: $postgres_mode" >&2; exit 2 ;;
esac
case "$redis_mode" in
  auto)
    if redis_nodes_available="$(limit_available redis redis-node-count)" && redis_memory_available="$(limit_available redis redis-memory-gb)" && capacity_at_least "$redis_nodes_available" "$redis_nodes" && capacity_at_least "$redis_memory_available" "$redis_memory"; then
      redis_mode="managed"
    else
      redis_mode="oke"
    fi
    ;;
  managed|oke) ;;
  *) echo "invalid redis_deployment_mode: $redis_mode" >&2; exit 2 ;;
esac
temporary_variables="$(mktemp "${VARIABLES_JSON}.XXXXXX")"
jq --arg postgres_mode "$postgres_mode" --arg redis_mode "$redis_mode" '.postgres_deployment_mode = $postgres_mode | .redis_deployment_mode = $redis_mode' "$VARIABLES_JSON" > "$temporary_variables"
mv "$temporary_variables" "$VARIABLES_JSON"
printf 'postgres_deployment_mode=%s\nredis_deployment_mode=%s\n' "$postgres_mode" "$redis_mode"
