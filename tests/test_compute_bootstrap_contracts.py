"""Contracts for private Compute bootstrap observability."""

from pathlib import Path


TEMPLATE = (
    Path(__file__).parents[1] / "modules/compute/templates/cloud-init.yaml.tftpl"
).read_text(encoding="utf-8")


def test_bootstrap_records_secret_free_phase_status():
    assert "/run/langfuse-bootstrap/status" in TEMPLATE
    assert "bootstrap-started" in TEMPLATE
    assert "bootstrap-failed" in TEMPLATE
    assert "langfuse-ready" in TEMPLATE


def test_bootstrap_checks_docker_compose_and_langfuse_readiness_locally():
    assert "systemctl is-active --quiet docker" in TEMPLATE
    assert "docker compose ps --status running" in TEMPLATE
    assert "/api/public/health?failIfDatabaseUnavailable=true" in TEMPLATE
    assert "/api/public/ready" in TEMPLATE


def test_bootstrap_status_does_not_include_generated_secrets():
    status_lines = "\n".join(
        line
        for line in TEMPLATE.splitlines()
        if "update_status" in line or "BOOTSTRAP_STATUS" in line
    )

    assert "NEXTAUTH_SECRET" not in status_lines
    assert "POSTGRES_PASSWORD" not in status_lines
    assert "REDIS_AUTH" not in status_lines
