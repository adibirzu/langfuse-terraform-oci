"""Contracts for the private in-VCN Langfuse Helm runner."""

from pathlib import Path


TEMPLATE = (
    Path(__file__).parents[1]
    / "modules/application-runner/templates/cloud-init.yaml.tftpl"
).read_text(encoding="utf-8")


def test_runner_is_a_first_boot_systemd_service_that_retries():
    assert "langfuse-application-runner.service" in TEMPLATE
    assert "Restart=on-failure" in TEMPLATE
    assert "WantedBy=multi-user.target" in TEMPLATE


def test_runner_installs_helm_and_validates_langfuse_end_to_end():
    assert "helm upgrade --install langfuse" in TEMPLATE
    assert "kubectl rollout status deployment/langfuse-web" in TEMPLATE
    assert "/api/public/health?failIfDatabaseUnavailable=true" in TEMPLATE
    assert "langfuse-ready" in TEMPLATE
