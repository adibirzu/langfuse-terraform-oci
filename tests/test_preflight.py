import importlib.util
from pathlib import Path

import pytest


SCRIPT = Path(__file__).parents[1] / "scripts" / "preflight.py"
SPEC = importlib.util.spec_from_file_location("preflight", SCRIPT)
preflight = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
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

