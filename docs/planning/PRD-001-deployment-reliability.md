# PRD-001: Deployment reliability and provider correctness

| Field | Value |
| --- | --- |
| Version | 1.1 |
| Status | In progress |
| Release state | Unreleased |
| Initiative owner | Terra (GPT-5.4) |
| Review owner | Luna (GPT-5.4) |

## Goal and scope

Make local Terraform, OCI Resource Manager, examples, and reusable modules resolve the intended OCI provider and authentication path consistently. The work covers provider source declarations, local profile propagation, OCI resource name portability, and regression tests. It does not change the private network architecture, add a new authentication method, or perform a live deployment.

## Decisions

- `oracle/oci` is the only accepted OCI provider source in every root and module that uses OCI resources or data sources.
- `oci_config_profile` is optional. A non-empty value selects a local config profile; an empty value leaves Resource Manager, resource-principal, instance-principal, and environment-based provider behavior untouched.
- Name truncation is deterministic and retains the workload suffix. Limits are encoded once per constrained resource type, and validation covers uniqueness as well as length.
- Generated `.terraform/` directories are disposable. Lockfiles are retained only where repository policy intentionally tracks them and must contain the canonical provider address.

## T-001 — Provider-address alignment

**Objective:** Eliminate implicit or legacy OCI provider resolution across every Terraform root and module.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** High
**Dependencies:** T-041
**State:** In progress
**Commit/evidence:** `4616a0c`; `./tests/end-to-end-local.sh` passed locally.

**Implementation steps**

1. Inventory all root and child modules containing `oci_*` resources/data sources and all committed lockfiles.
2. Add `required_providers.oci` with source `oracle/oci` and the repository's compatible version constraint to each applicable `versions.tf`.
3. Reinitialize each root with `terraform init -backend=false -upgrade`; inspect `terraform providers` for inherited provider addresses.
4. Remove legacy `hashicorp/oci` selections and only the lockfile entries proven to be generated or unintended.
5. Confirm packaged Resource Manager sources include provider declarations and exclude local initialization artifacts.

**Files/systems affected:** root `versions.tf`; `examples/*/versions.tf`; applicable `modules/*/versions.tf`; intentional `.terraform.lock.hcl` files; `scripts/package-orm.sh`; local Terraform provider cache.

**Tests:** run formatting; initialize and validate every root; assert `terraform providers` and lockfiles contain `registry.terraform.io/oracle/oci` and never `registry.terraform.io/hashicorp/oci`; run Resource Manager package inspection.

**Acceptance criteria**

- Every Terraform configuration that references OCI declares or correctly inherits `oracle/oci`.
- No validated root or committed lockfile resolves a legacy OCI provider address.
- Local roots and the packaged Resource Manager root initialize and validate without provider-address warnings.

**Rollback/cleanup:** Revert declaration changes as one unit if provider initialization regresses; delete generated `.terraform/` trees and uncommitted lockfiles, but do not remove a previously intentional lockfile without review.

## T-002 — Local profile contract

**Objective:** Support an explicit local OCI config profile without changing Resource Manager or principal-based authentication.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-001
**State:** In progress
**Commit/evidence:** `4616a0c`; local end-to-end validation passed with the optional profile contract present in every example root.

**Implementation steps**

1. Define `oci_config_profile` as an optional string in local entry roots that instantiate an OCI provider.
2. Set `config_file_profile` only when the normalized value is non-empty; do not set `auth`, `config_file`, or local paths.
3. Propagate the variable through examples and document the paired `OCI_CLI_PROFILE` / `TF_VAR_oci_config_profile` local contract.
4. Exercise explicit-profile and empty-profile configurations without printing the selected identity or config path.

**Files/systems affected:** `providers.tf`; `variables.tf`; `examples/compute/main.tf`; `examples/compute/variables.tf`; other local example roots as applicable; `README.md`; `tests/end-to-end-local.sh`.

**Tests:** static profile-propagation assertions; `terraform validate` with empty and non-default profile variable values; Resource Manager dry-run/package validation with the default empty value.

**Acceptance criteria**

- A local CAP run can select the same named profile for OCI CLI and Terraform explicitly.
- Empty `oci_config_profile` does not force config-file authentication and remains valid for Resource Manager/resource principals.
- No profile name, config path, key path, or identity is committed or printed in test evidence.

**Rollback/cleanup:** Remove only the optional provider argument and variable plumbing if authentication behavior regresses; keep the canonical provider declarations from T-001.

## T-003 — Long-name portability

**Objective:** Keep OKE cluster and node-pool names within OCI limits while preserving recognizable, unique workload suffixes.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-001
**State:** In progress
**Commit/evidence:** `4616a0c`; local end-to-end validation passed with deterministic cluster and node-pool name derivation checks.

**Implementation steps**

1. Document the enforced OCI length constraints for cluster and node-pool display names.
2. Derive deterministic local names by truncating only the project-name prefix and retaining `-oke` or the complete pool key.
3. Add variable validation for project names or pool keys that cannot yield a non-empty unique prefix.
4. Check all enabled pool names for length, stability between plans, and uniqueness after truncation.

**Files/systems affected:** `modules/oke/main.tf`; `modules/oke/variables.tf`; OKE unit/static assertions in `tests/end-to-end-local.sh`.

**Tests:** plan/console assertions at short, boundary, and over-boundary project-name lengths; multi-pool uniqueness assertion; repeated plan shows no name drift.

**Acceptance criteria**

- Maximum supported project names produce OCI-valid cluster and node-pool names.
- `-oke` and each full workload/pool suffix remain visible.
- Distinct enabled pools cannot collapse to the same name and names remain deterministic.

**Rollback/cleanup:** Revert name derivation before any live replacement if validation fails. If already applied, review the replacement plan and use the state-recovery procedure; never rename live OKE resources blindly.

## T-004 — Regression coverage

**Objective:** Make provider, profile, and naming regressions fail in the normal local end-to-end suite.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-001, T-002, T-003
**State:** In progress
**Commit/evidence:** `1b89818`, `4616a0c`; `tests/test_deployment_contracts.py` and `./tests/end-to-end-local.sh` passed.

**Implementation steps**

1. Discover Terraform roots dynamically rather than maintaining a partial hard-coded list.
2. Run isolated `init -backend=false`, `providers`, and `validate` checks using temporary data directories.
3. Add explicit assertions for profile propagation and empty-profile Resource Manager compatibility.
4. Add executable boundary tests for cluster/node-pool lengths and suffix uniqueness; avoid source-text-only checks where Terraform evaluation is available.
5. Ensure test cleanup removes temporary provider data regardless of success or failure.

**Files/systems affected:** `tests/end-to-end-local.sh`; optional focused test fixtures under `tests/`; `scripts/package-orm.sh` package assertions.

**Tests:** intentionally point a fixture at a legacy provider, omit profile plumbing, and exceed a name boundary to prove each assertion fails; then run the clean suite.

**Acceptance criteria**

- A provider-address regression, lost profile propagation, or invalid OKE name causes a clear non-zero test failure.
- Tests do not depend on a developer's default OCI profile and do not mutate OCI.
- Temporary `.terraform` data and probe roots are removed after the suite.

**Rollback/cleanup:** Remove only unstable assertions after capturing the failure reason; preserve root validation coverage and clean all test-created directories.

## Initiative acceptance and release

The initiative is complete when all four tasks are Done, every Terraform root resolves only the intended providers, long names validate, and both local explicit-profile and Resource Manager/default authentication paths remain supported. Roll out provider declarations and profile plumbing together, then naming and tests. Any plan showing unexpected resource replacement blocks release and is routed through PRD-002 state recovery.
