# PRD-004: Tenant readiness and installation UX

| Field | Value |
| --- | --- |
| Version | 1.2 |
| Status | Planned |
| Release state | Unreleased |
| Initiative owner | Terra (GPT-5.4) |
| Review owner | Luna (GPT-5.4) |

## Goal and scope

Fail before mutation when the authenticated tenant, compartment, region, availability domain, or selected architecture cannot support the requested deployment. Preflight remains read-only and emits a redacted, actionable pass/fail matrix. It may resolve an `auto` data-service mode only from confirmed numeric capacity; it must never reinterpret authentication, authorization, region, malformed response, or API failure as a capacity fallback.

## Decisions

- CLI identity, Terraform provider authentication mode, target compartment access, and service readiness are separate checks with separate results.
- The report schema is stable JSON for automation plus a concise human summary. It contains categories and counts, not OCIDs, profile names, addresses, or identity details.
- Selected architecture drives required checks. OKE and Compute have different quota, shape, network, and service prerequisites.
- Preflight writes nothing unless `--resolve-data-services` is explicitly selected and all checks needed for resolution pass; even then it updates only the caller-provided uncommitted variables file atomically.

## T-030 — IAM and profile readiness

**Objective:** Distinguish CLI identity, Terraform provider identity/mode, compartment reachability, and unsupported authentication paths.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-002
**State:** In progress
**Commit/evidence:** `c56bcd6`, `37fd866`; 22 preflight tests passed at 84.67% coverage.

**Implementation steps**

1. Define report checks for CLI authentication, requested local profile propagation, provider authentication mode, region subscription, target compartment visibility, and required read operations.
2. Validate that `OCI_CLI_PROFILE` and `TF_VAR_oci_config_profile` agree when an explicit local profile is required, without printing either value.
3. Identify Resource Manager/resource-principal contexts and reject config-file-only assumptions or unsupported mixed paths.
4. Classify authentication, authorization/not-found, region, invalid-input, and unknown failures independently.
5. Return actionable categories and stop before capacity checks when identity or reachability is unproven.

**Files/systems affected:** `scripts/preflight.py`; `scripts/preflight.sh`; `scripts/resolve-data-services.sh`; `README.md`; `tests/test_preflight.py`.

**Tests:** mocked explicit-profile match/mismatch; principal-based path; unavailable profile; inaccessible compartment; region subscription failure; output redaction.

**Acceptance criteria**

- The report states which authentication/reachability layer failed without exposing identity or topology.
- Local profile mismatch is detected before Terraform or OCI mutation.
- Resource Manager and supported principal paths pass without a local config profile.

**Rollback/cleanup:** Preserve the existing safe failure behavior if richer detection is uncertain; preflight must fail closed and leave runtime files unchanged.

## T-031 — Capacity/readiness matrix

**Objective:** Check the numeric capacity and architecture prerequisites required by the selected OKE or Compute deployment.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** High
**Dependencies:** T-030
**State:** In progress
**Commit/evidence:** `37fd866`; baseline service-capacity checks remain covered, while Flex/AD architecture coverage is pending.

**Implementation steps**

1. Derive requirements from runtime variables: target, pool counts/sizes, Flex OCPUs/memory, selected AD, and PostgreSQL/Redis deployment modes.
2. For OKE, check enhanced-cluster quota, node-pool/Flex core and memory availability, compatible image/shape in the selected AD, and network/private-runner prerequisites.
3. For Compute, check selected image/shape/AD and Flex core/memory plus private subnet/NAT/NSG contract.
4. Check managed PostgreSQL and OCI Cache numeric capacity only when selected or `auto`; check in-cluster resource requirements when mode is `oke`.
5. Emit per-check `required`, `available` where numeric, status, failure category, and resolved mode. Permit `auto -> oke` only when a successful numeric response is below requirement.

**Files/systems affected:** `scripts/preflight.py`; runtime variables schema/template; `tests/test_preflight.py`; OCI Limits, Compute, OKE, PostgreSQL, Cache, image, and network read APIs.

**Tests:** sufficient/boundary/insufficient numeric capacity; unavailable AD/shape/image; OKE versus Compute matrix; explicit modes; auth/API errors never triggering fallback.

**Acceptance criteria**

- The matrix accounts for the selected architecture and reports every required check before apply.
- Only confirmed numeric PostgreSQL/Cache shortfall changes an `auto` mode to `oke`.
- Unknown, permission, region, malformed, or unavailable responses block installation rather than masquerading as capacity.

**Rollback/cleanup:** Remove a newly added check only if its OCI API cannot produce a reliable signal; mark it `unverified` and block apply rather than assuming readiness.

## T-032 — Actionable remediation

**Objective:** Give exact, non-secret corrective actions for every preflight failure class.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-030, T-031
**State:** In progress
**Commit/evidence:** `cb29f8f`, `d807876`; safe remediation now covers authentication, authorization, numeric capacity, invalid input, and unknown API errors. Documentation expansion remains pending.

**Implementation steps**

1. Map each stable error code to a short explanation, safe verification command template, and corrective action.
2. Cover IAM/authentication, profile mismatch, compartment/region, quota/capacity, AD/shape/image, private endpoint access, network contract, and OCI name constraints.
3. Use placeholders for all tenancy, compartment, profile, endpoint, and resource values.
4. Link report codes to the relevant README, troubleshooting, security, or operations section without duplicating policy prose.
5. Review commands for read-only behavior and redaction.

**Files/systems affected:** `docs/troubleshooting.md`; `README.md`; `docs/security-model.md`; preflight message catalog/report rendering.

**Tests:** snapshot/table test that every emitted error code has one remediation entry; redaction gate; human dry run from a fresh environment.

**Acceptance criteria**

- Every preflight failure code has a specific next action and safe verification step.
- Remediation never suggests public exposure, broad tenancy policy, blind retries, or treating IAM errors as capacity.
- Documentation contains placeholders only and has no internal topology.

**Rollback/cleanup:** Remove unsafe command examples immediately; retain the failure code and direct the user to an authorized administrator until safe remediation exists.

## T-033 — Preflight contract tests

**Objective:** Lock down capacity fallback, authentication diagnostics, profile handling, and no-mutation behavior.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-030, T-031, T-032
**State:** In progress
**Commit/evidence:** `c56bcd6`, `37fd866`; no-mutation and authentication-context test coverage is green at 84.67%.

**Implementation steps**

1. Add parameterized unit tests for every report status, failure category, target, and mode transition.
2. Add subprocess integration tests with a fake OCI executable to verify command arguments, sequencing, exit codes, and sanitized output.
3. Snapshot the variables file before failures and prove byte-for-byte no mutation; test atomic successful resolution separately.
4. Add profile mismatch, principal auth, insufficient numeric capacity, malformed response, and API error cases.
5. Measure the preflight module at 80% or greater branch/line coverage and include it in the normal local suite.

**Files/systems affected:** `tests/test_preflight.py`; new test fixtures/helpers under `tests/`; `tests/end-to-end-local.sh`; preflight scripts.

**Tests:** `pytest` with coverage; local end-to-end suite; deliberate mutation and fallback regressions to prove tests fail.

**Acceptance criteria**

- All supported auth, target, service-mode, and failure categories have automated coverage.
- Failed preflight never changes the variables file or calls a mutating OCI command.
- Coverage for the preflight implementation is at least 80%, and the suite is deterministic without OCI credentials.

**Rollback/cleanup:** Keep no-mutation and auth-versus-capacity tests even if a flaky service-specific fixture is quarantined; remove all temporary reports and fake CLI artifacts.

## Initiative acceptance and release

Complete when an installer receives a stable redacted matrix before apply, profile/auth/reachability are distinguished, the selected architecture is fully checked, remediation exists for every error code, and tests prove safe fallback plus no mutation. Any ambiguous identity, unverified prerequisite, missing remediation, or nonnumeric `auto` fallback blocks release.
