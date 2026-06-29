"""Repository-level deployment contracts that do not require OCI credentials."""

from pathlib import Path


ROOT = Path(__file__).parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def test_every_local_root_declares_the_oracle_oci_provider():
    for path in (
        "examples/compute/versions.tf",
        "examples/private/versions.tf",
        "examples/public-edge/versions.tf",
    ):
        assert 'source  = "oracle/oci"' in read(path)


def test_examples_propagate_the_optional_local_profile_contract():
    for root in ("examples/private", "examples/public-edge"):
        assert 'variable "oci_config_profile"' in read(f"{root}/variables.tf")
        assert "oci_config_profile = var.oci_config_profile" in read(f"{root}/main.tf")


def test_orm_stack_removes_local_profile_before_uploading_runtime_variables():
    script = read("scripts/orm-stack.sh")

    assert 'del(.oci_config_profile)' in script
    assert 'orm-runtime-variables.json' in script


def test_compute_refuses_a_public_ip_before_creating_a_private_deployment():
    example = read("examples/compute/variables.tf")
    module = read("modules/compute/main.tf")

    assert "assign_public_ip must remain false" in example
    assert "assign_public_ip must remain false" in module


def test_helm_stage_requires_a_declared_verified_private_runner():
    variables = read("variables.tf")
    deployment = read("main.tf")

    assert 'variable "application_stage_runner"' in variables
    assert 'variable "private_application_runner_ready"' in variables
    assert "terraform_data\" \"private_application_stage\"" in deployment
    assert "private_application_runner_ready" in deployment
    assert "application_stage_runner" in deployment


def test_langfuse_workload_identity_uses_one_explicit_service_account():
    values = read("modules/langfuse/main.tf")

    assert 'serviceAccount = {' in values
    assert 'name   = var.workload_service_account' in values
    assert 'create = true' in values


def test_workload_identity_name_is_exposed_as_a_validated_module_input():
    variables = read("modules/langfuse/variables.tf")

    assert 'variable "workload_service_account"' in variables
    assert "must be a DNS-1123 label" in variables
