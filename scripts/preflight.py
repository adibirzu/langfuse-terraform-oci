#!/usr/bin/env python3
"""Read-only, tenancy-agnostic OCI deployment preflight.

The script intentionally makes architecture fallbacks only after OCI returns a
numeric capacity value. Authentication, policy, region, and API errors are
deployment blockers: treating them as capacity exhaustion hides unsafe setup.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Any, Mapping


class PreflightError(RuntimeError):
    """A prerequisite could not be verified safely."""


class CapacityError(PreflightError):
    """OCI did not return a usable capacity value."""


REMEDIATIONS = {
    "authentication": "Authenticate the OCI CLI with the intended non-secret local or principal-based method, then rerun preflight.",
    "NotAuthorizedOrNotFound": "Verify the target compartment, region, and least-privilege IAM policy before retrying; do not treat this as capacity.",
    "capacity": "Request or select confirmed numeric capacity, or let an auto data-service mode use its supported OKE fallback.",
    "InvalidParameter": "Correct the runtime variables, selected region, availability domain, or service limit request before retrying.",
    "unknown": "Capture raw OCI error output locally for an administrator, redact it, and resolve the API failure before retrying.",
}


def remediation(category: str) -> str:
    """Return safe next-step guidance for a classified preflight failure."""
    try:
        return REMEDIATIONS[category]
    except KeyError as exc:
        raise PreflightError(f"Unsupported preflight failure category: {category!r}") from exc


def classify_oci_failure(message: str) -> str:
    lowered = message.lower()
    if "limitexceeded" in lowered or "servicelimitexceeded" in lowered:
        return "capacity"
    if "notauthenticated" in lowered or "401" in lowered:
        return "authentication"
    if "notauthorizedornotfound" in lowered or "authorization failed" in lowered:
        return "NotAuthorizedOrNotFound"
    if "invalidparameter" in lowered or "400" in lowered:
        return "InvalidParameter"
    return "unknown"


def _capacity(value: int | float | str | CapacityError | None, label: str) -> float:
    if isinstance(value, CapacityError):
        raise PreflightError(str(value))
    if value is None:
        raise PreflightError(f"No verified OCI capacity value for {label}.")
    try:
        number = float(value)
    except (TypeError, ValueError) as exc:
        raise PreflightError(f"Invalid OCI capacity value for {label}: {value!r}") from exc
    if number < 0:
        raise PreflightError(f"Invalid negative OCI capacity value for {label}: {value!r}")
    return number


def _resolve_mode(mode: str, available: int | float | str | CapacityError | None, required: int, label: str) -> str:
    if mode in {"managed", "oke"}:
        return mode
    if mode != "auto":
        raise PreflightError(f"Invalid {label} deployment mode: {mode!r}")
    return "managed" if _capacity(available, label) >= required else "oke"


def resolve_data_service_modes(
    *,
    postgres_mode: str,
    redis_mode: str,
    postgres_available: int | float | str | CapacityError | None,
    redis_nodes_available: int | float | str | CapacityError | None,
    redis_memory_available: int | float | str | CapacityError | None,
    redis_nodes_required: int,
    redis_memory_required: int,
) -> dict[str, str]:
    """Resolve auto data-service modes from confirmed capacity only."""
    return {
        "postgres_deployment_mode": _resolve_mode(
            postgres_mode, postgres_available, 1, "PostgreSQL DB systems"
        ),
        "redis_deployment_mode": (
            "managed"
            if redis_mode == "auto"
            and _capacity(redis_nodes_available, "OCI Cache nodes") >= redis_nodes_required
            and _capacity(redis_memory_available, "OCI Cache memory") >= redis_memory_required
            else _resolve_mode(redis_mode, 0, 1, "Redis")
        ),
    }


def _run_oci(oci_bin: str, args: list[str]) -> str:
    completed = subprocess.run(
        [oci_bin, *args], text=True, capture_output=True, check=False, env=os.environ.copy()
    )
    if completed.returncode:
        category = classify_oci_failure(completed.stderr)
        raise CapacityError(
            f"OCI prerequisite check failed ({category}): {completed.stderr.strip() or 'no error detail'}"
        )
    return completed.stdout.strip()


def read_available_capacity(oci_bin: str, compartment_id: str, service: str, limit: str) -> float:
    raw = _run_oci(
        oci_bin,
        [
            "limits",
            "resource-availability",
            "get",
            "--service-name",
            service,
            "--limit-name",
            limit,
            "--compartment-id",
            compartment_id,
            "--query",
            "data.available",
            "--raw-output",
        ],
    )
    return _capacity(raw, f"{service}/{limit}")


def verify_identity(oci_bin: str) -> None:
    _run_oci(
        oci_bin,
        ["iam", "region-subscription", "list", "--query", 'data[0]."region-name"', "--raw-output"],
    )


def verify_compartment_access(oci_bin: str, compartment_id: str) -> None:
    """Prove the authenticated principal can resolve the selected compartment."""
    _run_oci(
        oci_bin,
        [
            "iam",
            "compartment",
            "get",
            "--compartment-id",
            compartment_id,
            "--query",
            "data.id",
            "--raw-output",
        ],
    )


def auth_context(values: Mapping[str, Any], env: Mapping[str, str]) -> dict[str, str]:
    """Return a redacted provider-auth mode and reject unsafe local mismatches."""
    terraform_profile = str(values.get("oci_config_profile", "")).strip()
    cli_profile = str(env.get("OCI_CLI_PROFILE", "")).strip()
    resource_principal = bool(str(env.get("OCI_RESOURCE_PRINCIPAL_VERSION", "")).strip())

    if resource_principal and terraform_profile:
        raise PreflightError("A local config profile cannot be used with resource-principal authentication.")
    if terraform_profile and cli_profile and terraform_profile != cli_profile:
        raise PreflightError("OCI CLI and Terraform profiles differ.")
    if cli_profile and not terraform_profile:
        raise PreflightError("An explicit OCI CLI profile must be mirrored in Terraform before preflight.")
    if terraform_profile and not cli_profile:
        raise PreflightError("An explicit Terraform profile must match OCI_CLI_PROFILE before preflight.")
    if resource_principal:
        return {"mode": "resource_principal"}
    if terraform_profile:
        return {"mode": "config_file"}
    return {"mode": "provider_default"}


def read_availability_domain(oci_bin: str, compartment_id: str) -> str:
    value = _run_oci(
        oci_bin,
        [
            "iam",
            "availability-domain",
            "list",
            "--compartment-id",
            compartment_id,
            "--query",
            "data[0].name",
            "--raw-output",
        ],
    )
    if not value or value == "null":
        raise PreflightError("No availability domain is available in the target tenancy.")
    return value


def _integer(values: dict[str, Any], key: str, default: int) -> int:
    value = values.get(key, default)
    try:
        result = int(value)
    except (TypeError, ValueError) as exc:
        raise PreflightError(f"{key} must be an integer.") from exc
    if result < 1:
        raise PreflightError(f"{key} must be at least one.")
    return result


def inspect(
    values: dict[str, Any],
    compartment_id: str,
    target: str,
    oci_bin: str,
    env: Mapping[str, str] | None = None,
) -> dict[str, Any]:
    if target not in {"oke", "compute"}:
        raise PreflightError("target must be 'oke' or 'compute'.")
    if not compartment_id or compartment_id.startswith("${"):
        raise PreflightError("A concrete runtime compartment ID is required for preflight.")

    context = auth_context(values, os.environ if env is None else env)
    verify_identity(oci_bin)
    verify_compartment_access(oci_bin, compartment_id)
    availability_domain = read_availability_domain(oci_bin, compartment_id)
    checks: list[dict[str, Any]] = []

    def capacity(service: str, limit: str, required: int) -> float:
        available = read_available_capacity(oci_bin, compartment_id, service, limit)
        checks.append(
            {"service": service, "limit": limit, "required": required, "available": available}
        )
        if available < required:
            raise PreflightError(
                f"Insufficient {service}/{limit}: need {required}, OCI reports {available}."
            )
        return available

    if target == "oke":
        capacity("container-engine", "enhanced-cluster-count", 1)

    postgres_mode = str(values.get("postgres_deployment_mode", "auto"))
    redis_mode = str(values.get("redis_deployment_mode", "auto"))
    redis_nodes = _integer(values, "redis_node_count", 3)
    redis_memory = _integer(values, "redis_node_memory_gb", 16)
    postgres_available = (
        read_available_capacity(oci_bin, compartment_id, "postgresql", "dbsystem-count")
        if postgres_mode in {"auto", "managed"}
        else None
    )
    redis_nodes_available = (
        read_available_capacity(oci_bin, compartment_id, "redis", "redis-node-count")
        if redis_mode in {"auto", "managed"}
        else None
    )
    redis_memory_available = (
        read_available_capacity(oci_bin, compartment_id, "redis", "redis-memory-gb")
        if redis_mode in {"auto", "managed"}
        else None
    )
    if postgres_available is not None:
        checks.append({"service": "postgresql", "limit": "dbsystem-count", "required": 1, "available": postgres_available})
    if redis_nodes_available is not None:
        checks.append({"service": "redis", "limit": "redis-node-count", "required": redis_nodes, "available": redis_nodes_available})
    if redis_memory_available is not None:
        checks.append({"service": "redis", "limit": "redis-memory-gb", "required": redis_memory, "available": redis_memory_available})

    if postgres_mode == "managed" and postgres_available is not None and postgres_available < 1:
        raise PreflightError("Insufficient postgresql/dbsystem-count for managed PostgreSQL.")
    if redis_mode == "managed" and (
        redis_nodes_available is None
        or redis_memory_available is None
        or redis_nodes_available < redis_nodes
        or redis_memory_available < redis_memory
    ):
        raise PreflightError("Insufficient OCI Cache capacity for managed Redis.")

    modes = resolve_data_service_modes(
        postgres_mode=postgres_mode,
        redis_mode=redis_mode,
        postgres_available=postgres_available,
        redis_nodes_available=redis_nodes_available,
        redis_memory_available=redis_memory_available,
        redis_nodes_required=redis_nodes,
        redis_memory_required=redis_memory,
    )
    return {
        "target": target,
        "auth": context,
        "availability_domain": availability_domain,
        "checks": checks,
        "resolved_modes": modes,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--variables", required=True, type=Path, help="Runtime ORM variables JSON")
    parser.add_argument("--compartment-id", required=True)
    parser.add_argument("--target", default="oke", choices=("oke", "compute"))
    parser.add_argument("--oci-bin", default=os.environ.get("OCI_BIN", "oci"))
    parser.add_argument("--resolve-data-services", action="store_true")
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()
    try:
        values = json.loads(args.variables.read_text(encoding="utf-8"))
        report = inspect(values, args.compartment_id, args.target, args.oci_bin)
        if args.resolve_data_services:
            values.update(report["resolved_modes"])
            if args.target == "oke":
                values["node_pool_availability_domain"] = report["availability_domain"]
            args.variables.write_text(json.dumps(values, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        output = json.dumps(report, indent=2, sort_keys=True)
        if args.report:
            args.report.write_text(output + "\n", encoding="utf-8")
        print(output)
        return 0
    except (OSError, ValueError, PreflightError) as exc:
        print(f"preflight: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
