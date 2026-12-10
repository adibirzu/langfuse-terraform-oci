"""Contracts for the non-mutating Resource Manager recovery inspection."""

from pathlib import Path


SCRIPT = (Path(__file__).parents[1] / "scripts/orm-stack.sh").read_text(encoding="utf-8")


def test_recovery_inspection_is_available_and_requires_a_stack():
    assert "recovery)" in SCRIPT
    assert ': "${ORM_STACK_ID:?set ORM_STACK_ID}"' in SCRIPT


def test_recovery_inspection_collects_only_read_only_signals():
    recovery = SCRIPT.split("  recovery)", 1)[1].split("  destroy)", 1)[0]

    assert "oci resource-manager stack get" in recovery
    assert "oci resource-manager job list" in recovery
    assert "oci resource-manager stack detect-drift" in recovery
    assert "create-apply-job" not in recovery
    assert "create-destroy-job" not in recovery


def test_recovery_help_explains_that_a_fresh_plan_is_required():
    assert "recovery             Inspect stack/job/drift state without mutation; review a fresh plan before retrying." in SCRIPT


def test_update_stack_reuses_sanitized_runtime_variables_and_fresh_source():
    assert "update-stack)" in SCRIPT
    update = SCRIPT.split("  update-stack)", 1)[1].split("  plan)", 1)[0]

    assert "prepare_orm_variables" in update
    assert "resource-manager stack update" in update
    assert '"file://$ORM_RUNTIME_VARIABLES_JSON"' in update


def test_wait_stops_on_every_terminal_job_state():
    assert "wait)" in SCRIPT
    wait = SCRIPT.split("  wait)", 1)[1].split("  logs)", 1)[0]

    assert "SUCCEEDED|FAILED|CANCELED" in wait
    assert "ORM_WAIT_MAX_ATTEMPTS" in wait
