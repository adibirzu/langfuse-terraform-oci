import importlib.util
import json
from pathlib import Path
import subprocess
import sys

import pytest


SCRIPT = Path(__file__).parents[1] / "scripts" / "preflight.py"
SPEC = importlib.util.spec_from_file_location("preflight", SCRIPT)
preflight = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
sys.modules["preflight"] = preflight
SPEC.loader.exec_module(preflight)


def test_auto_uses_managed_services_when_confirmed_capacity_is_sufficient():
    decision = preflight.resolve_data_service_modes(
        postgres_mode="auto",
        redis_mode="auto",
        postgres_available=1,
        redis_nodes_available=3,
        redis_memory_available=16,
        redis_nodes_required=3,
        redis_memory_required=16,
    )

    assert decision == {"postgres_deployment_mode": "managed", "redis_deployment_mode": "managed"}


def test_auto_falls_back_only_when_confirmed_capacity_is_insufficient():
    decision = preflight.resolve_data_service_modes(
        postgres_mode="auto",
        redis_mode="auto",
        postgres_available=0,
        redis_nodes_available=2,
        redis_memory_available=32,
        redis_nodes_required=3,
        redis_memory_required=16,
    )

    assert decision == {"postgres_deployment_mode": "oke", "redis_deployment_mode": "oke"}


@pytest.mark.parametrize("error", ["NotAuthorizedOrNotFound", "NotAuthenticated", "InvalidParameter"])
def test_auto_never_converts_oci_errors_into_architecture_fallbacks(error):
    with pytest.raises(preflight.PreflightError, match=error):
        preflight.resolve_data_service_modes(
            postgres_mode="auto",
            redis_mode="auto",
            postgres_available=preflight.CapacityError(error),
            redis_nodes_available=3,
            redis_memory_available=16,
            redis_nodes_required=3,
            redis_memory_required=16,
        )


def test_explicit_mode_is_preserved_without_capacity_lookup():
    decision = preflight.resolve_data_service_modes(
        postgres_mode="oke",
        redis_mode="managed",
        postgres_available=None,
        redis_nodes_available=None,
        redis_memory_available=None,
        redis_nodes_required=3,
        redis_memory_required=16,
    )

    assert decision == {"postgres_deployment_mode": "oke", "redis_deployment_mode": "managed"}


def test_limit_error_is_classified_as_a_capacity_signal():
    assert preflight.classify_oci_failure("ServiceError: LimitExceeded") == "capacity"


@pytest.mark.parametrize(
    ("message", "category"),
    [
        ("NotAuthenticated", "authentication"),
        ("Authorization failed or requested resource not found", "NotAuthorizedOrNotFound"),
        ("InvalidParameter", "InvalidParameter"),
    ],
)
def test_oci_failure_classification_is_actionable(message, category):
    assert preflight.classify_oci_failure(message) == category


def test_capacity_rejects_unknown_and_negative_values():
    with pytest.raises(preflight.PreflightError):
        preflight._capacity("unknown", "Redis")
    with pytest.raises(preflight.PreflightError):
        preflight._capacity(-1, "Redis")


def test_oci_runner_converts_cli_failure_to_a_safe_preflight_error(monkeypatch):
    monkeypatch.setattr(
        preflight.subprocess,
        "run",
        lambda *args, **kwargs: subprocess.CompletedProcess(args, 1, "", "NotAuthenticated"),
    )

    with pytest.raises(preflight.CapacityError, match="authentication"):
        preflight._run_oci("oci", ["iam", "region-subscription", "list"])


@pytest.mark.parametrize("value", ["", "null"])
def test_availability_domain_requires_a_real_value(monkeypatch, value):
    monkeypatch.setattr(preflight, "_run_oci", lambda *_: value)

    with pytest.raises(preflight.PreflightError, match="No availability domain"):
        preflight.read_availability_domain("oci", "compartment-placeholder")


def test_inspect_checks_oke_and_resolves_capacity(monkeypatch):
    capacities = {
        ("container-engine", "enhanced-cluster-count"): 1,
        ("postgresql", "dbsystem-count"): 1,
        ("redis", "redis-node-count"): 3,
        ("redis", "redis-memory-gb"): 16,
    }
    monkeypatch.setattr(preflight, "verify_identity", lambda _: None)
    monkeypatch.setattr(preflight, "verify_compartment_access", lambda *_: None)
    monkeypatch.setattr(preflight, "read_availability_domain", lambda *_: "AD-EXAMPLE")
    monkeypatch.setattr(
        preflight,
        "read_available_capacity",
        lambda _bin, _compartment, service, limit: capacities[(service, limit)],
    )

    report = preflight.inspect(
        {"postgres_deployment_mode": "auto", "redis_deployment_mode": "auto"},
        "compartment-placeholder",
        "oke",
        "oci",
    )

    assert report["resolved_modes"] == {
        "postgres_deployment_mode": "managed",
        "redis_deployment_mode": "managed",
    }
    assert report["availability_domain"] == "AD-EXAMPLE"
    assert len(report["checks"]) == 4


def test_inspect_stops_before_apply_when_oke_capacity_is_insufficient(monkeypatch):
    monkeypatch.setattr(preflight, "verify_identity", lambda _: None)
    monkeypatch.setattr(preflight, "verify_compartment_access", lambda *_: None)
    monkeypatch.setattr(preflight, "read_availability_domain", lambda *_: "AD-EXAMPLE")
    monkeypatch.setattr(preflight, "read_available_capacity", lambda *_: 0)

    with pytest.raises(preflight.PreflightError, match="container-engine/enhanced-cluster-count"):
        preflight.inspect({}, "compartment-placeholder", "oke", "oci")


def test_inspect_rejects_explicit_managed_postgres_without_capacity(monkeypatch):
    monkeypatch.setattr(preflight, "verify_identity", lambda _: None)
    monkeypatch.setattr(preflight, "verify_compartment_access", lambda *_: None)
    monkeypatch.setattr(preflight, "read_availability_domain", lambda *_: "AD-EXAMPLE")
    monkeypatch.setattr(preflight, "read_available_capacity", lambda *_: 0)

    with pytest.raises(preflight.PreflightError, match="postgresql/dbsystem-count"):
        preflight.inspect(
            {"postgres_deployment_mode": "managed", "redis_deployment_mode": "oke"},
            "compartment-placeholder",
            "compute",
            "oci",
        )


def test_main_writes_concrete_modes_only_after_success(monkeypatch, tmp_path):
    variables = tmp_path / "variables.json"
    variables.write_text(json.dumps({"postgres_deployment_mode": "auto", "redis_deployment_mode": "auto"}))
    monkeypatch.setattr(
        preflight,
        "inspect",
        lambda *_: {"target": "oke", "availability_domain": "AD-EXAMPLE", "checks": [], "resolved_modes": {
            "postgres_deployment_mode": "oke", "redis_deployment_mode": "managed"
        }},
    )
    monkeypatch.setattr(
        sys,
        "argv",
        ["preflight.py", "--variables", str(variables), "--compartment-id", "compartment-placeholder", "--resolve-data-services"],
    )

    assert preflight.main() == 0
    resolved = json.loads(variables.read_text())
    assert resolved["postgres_deployment_mode"] == "oke"
    assert resolved["node_pool_availability_domain"] == "AD-EXAMPLE"


def test_auth_context_rejects_mismatched_local_profiles():
    with pytest.raises(preflight.PreflightError, match="profiles differ"):
        preflight.auth_context(
            {"oci_config_profile": "terraform-profile"},
            {"OCI_CLI_PROFILE": "cli-profile"},
        )


def test_auth_context_rejects_config_profile_with_resource_principal():
    with pytest.raises(preflight.PreflightError, match="resource-principal"):
        preflight.auth_context(
            {"oci_config_profile": "local-profile"},
            {"OCI_RESOURCE_PRINCIPAL_VERSION": "2.2"},
        )


def test_auth_context_reports_only_the_authentication_mode():
    context = preflight.auth_context(
        {"oci_config_profile": "local-profile"},
        {"OCI_CLI_PROFILE": "local-profile"},
    )

    assert context == {"mode": "config_file"}


def test_inspect_includes_sanitized_auth_context(monkeypatch):
    capacities = {
        ("container-engine", "enhanced-cluster-count"): 1,
        ("postgresql", "dbsystem-count"): 1,
        ("redis", "redis-node-count"): 3,
        ("redis", "redis-memory-gb"): 16,
    }
    monkeypatch.setattr(preflight, "verify_identity", lambda _: None)
    monkeypatch.setattr(preflight, "verify_compartment_access", lambda *_: None)
    monkeypatch.setattr(preflight, "read_availability_domain", lambda *_: "AD-EXAMPLE")
    monkeypatch.setattr(
        preflight,
        "read_available_capacity",
        lambda _bin, _compartment, service, limit: capacities[(service, limit)],
    )

    report = preflight.inspect(
        {"oci_config_profile": "local-profile"},
        "compartment-placeholder",
        "oke",
        "oci",
        env={"OCI_CLI_PROFILE": "local-profile"},
    )

    assert report["auth"] == {"mode": "config_file"}


@pytest.mark.parametrize(
    ("category", "expected"),
    [
        ("authentication", "Authenticate the OCI CLI"),
        ("NotAuthorizedOrNotFound", "target compartment"),
        ("capacity", "numeric capacity"),
        ("InvalidParameter", "runtime variables"),
        ("unknown", "raw OCI error output"),
    ],
)
def test_remediation_is_actionable_without_exposing_runtime_values(category, expected):
    remediation = preflight.remediation(category)

    assert expected in remediation
    assert "ocid1." not in remediation
    assert "public endpoint" not in remediation.lower()


def test_remediation_rejects_unknown_categories():
    with pytest.raises(preflight.PreflightError, match="Unsupported preflight failure category"):
        preflight.remediation("made-up-category")
