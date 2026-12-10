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


def test_oke_uses_distinct_private_subnets_for_services_and_node_pools():
    root_variables = read("variables.tf")
    root = read("main.tf")
    network = read("modules/network/main.tf")
    oke = read("modules/oke/main.tf")

    assert 'variable "node_pool_subnet_cidr"' in root_variables
    assert "node_pool_subnet_cidr  = var.node_pool_subnet_cidr" in root
    assert 'resource "oci_core_subnet" "node_pool"' in network
    assert "service_subnet_id   = module.network.oke_subnet_id" in root
    assert "node_pool_subnet_id = module.network.node_pool_subnet_id" in root
    assert "service_lb_subnet_ids = [var.service_subnet_id]" in oke
    assert "subnet_id           = var.node_pool_subnet_id" in oke


def test_oke_network_allows_required_private_control_plane_and_node_ports():
    network = read("modules/network/main.tf")

    assert 'resource "oci_core_network_security_group_security_rule" "oke_api_from_nodes"' in network
    assert 'resource "oci_core_network_security_group_security_rule" "oke_nodes_from_api"' in network
    assert "source                    = var.node_pool_subnet_cidr" in network
    assert "source                    = var.oke_subnet_cidr" in network
    assert "min = 6443" in network
    assert "min = 12250" in network
    assert "min = 10250" in network


def test_private_application_runner_is_explicit_and_has_no_public_management_path():
    root_variables = read("variables.tf")
    root = read("main.tf")
    normalized_root = "\n".join(" ".join(line.split()) for line in root.splitlines())

    assert 'variable "enable_application_runner"' in root_variables
    assert 'module "application_runner"' in root
    assert "count = var.enable_application_runner ? 1 : 0" in normalized_root
    assert "assign_public_ip = false" in normalized_root
    assert "cluster_id = module.oke.cluster_id" in normalized_root


def test_private_runner_identity_is_bound_to_the_single_runner_instance():
    root_variables = read("variables.tf")
    root = read("main.tf")
    runner_outputs = read("modules/application-runner/outputs.tf")

    assert 'variable "tenancy_id"' in root_variables
    assert 'resource "oci_identity_dynamic_group" "application_runner"' in root
    assert "instance.id = '${module.application_runner[0].instance_id}'" in root
    assert 'resource "oci_identity_policy" "application_runner"' in root
    assert 'to manage cluster-family in compartment id ${var.compartment_id}' in root
    assert 'output "instance_id"' in runner_outputs


def test_oke_stack_guard_reuses_an_active_cluster_before_creating_one():
    script = read("scripts/ensure-oke-stack.sh")

    assert 'ce cluster list' in script
    assert '"lifecycle-state" == "ACTIVE"' in script
    assert 'cluster-reused' in script
    assert 'orm-stack.sh" install' in script


def test_compute_refuses_a_public_ip_before_creating_a_private_deployment():
    example = read("examples/compute/variables.tf")
    example_main = read("examples/compute/main.tf")
    module = read("modules/compute/main.tf")

    assert "assign_public_ip must remain false" in example
    assert 'variable "node_pool_subnet_cidr"' in example
    assert "node_pool_subnet_cidr  = var.node_pool_subnet_cidr" in example_main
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
