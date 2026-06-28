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
