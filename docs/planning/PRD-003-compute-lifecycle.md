# PRD-003: Compute Docker Compose lifecycle

| Field | Value |
| --- | --- |
| Version | 1.2 |
| Status | Planned |
| Release state | Unreleased |
| Initiative owner | Terra (GPT-5.4) |
| Review owner | Luna (GPT-5.4) |

## Goal and scope

Make the standalone OCI Compute Docker Compose path private, observable, reproducible, and safely disposable. This path is for development, evaluation, or small non-HA use. It does not claim OKE-grade availability, introduce public SSH, or persist generated application secrets in Terraform outputs or repository files.

## Decisions

- The default path creates a VCN, NAT gateway, private subnet, and restricted NSG. Existing-network mode requires an explicitly private subnet and at least one reviewed NSG.
- The instance has no public IP. Bootstrap validation uses OCI-native private control/telemetry or an approved in-VCN runner, not inbound internet access.
- Cloud-init writes detailed logs locally while the validation surface exposes only phase, status, and sanitized error summaries.
- Every live test uses a unique project tag so success and partial-failure teardown can be proven safely.

## T-020 — Standalone Compute network

**Objective:** Finalize and validate both self-created and existing private-network contracts.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-001, T-003
**State:** In progress
**Commit/evidence:** `4616a0c`; public-IP requests now fail before the private Compute instance can be created. Live network proof remains pending.

**Implementation steps**

1. Verify `create_network=true` creates only the required VCN, NAT, routing, private subnet, and egress NSG resources.
2. Validate `create_network=false` requires a concrete private `subnet_id` plus non-empty `nsg_ids` and creates no network resources.
3. Assert `assign_public_ip=false`; reject or explicitly gate any incompatible value before plan/apply.
4. Validate routes and security rules permit required outbound package, registry, Git, and Object Storage traffic without broad inbound rules.
5. Propagate project tags to every created resource.

**Files/systems affected:** `examples/compute/*`; `modules/network/*`; `modules/compute/*`; `scripts/verify-no-public.sh`.

**Tests:** Terraform validation for both modes; negative missing-input tests; generated plan checks for public IP/open ingress; CAP network plan and reachability proof.

**Acceptance criteria**

- Default mode creates a private subnet with NAT-only egress and no public ingress or IP.
- Existing-network mode creates no network resources and rejects missing/private-contract inputs.
- All created resources carry the unique project tag.

**Rollback/cleanup:** Destroy only resources owned by the example. Existing subnet/NSGs are references and must never be removed by this stack.

## T-021 — Bootstrap observability

**Objective:** Expose safe progress and health signals for cloud-init, Docker, Compose, and Langfuse without public SSH.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-020, T-030
**State:** In progress
**Commit/evidence:** `04b6cab`, `1d666dc`; 31 local contract/preflight tests passed, and cloud-init now records sanitized phase status plus local readiness checks.

**Implementation steps**

1. Add explicit cloud-init phases with fail-fast error handling and a root-readable status artifact containing no secrets.
2. Select a private observation path, such as OCI Run Command through a least-privilege dynamic group or an in-VCN smoke runner.
3. Check cloud-init completion, Docker daemon state, Compose project state, container health, and local Langfuse health/ready endpoints.
4. Sanitize command output and document where detailed instance-local logs remain available for authorized diagnosis.
5. Bound polling with actionable timeout/failure states.

**Files/systems affected:** `modules/compute/templates/cloud-init.yaml.tftpl`; `modules/compute/*`; a private validation script/module; `docs/operations.md`; OCI agent/dynamic-group policy if Run Command is selected.

**Tests:** template rendering and shell syntax; unit tests for status parsing/redaction/timeouts; failed package install and failed container health fixtures; private CAP validation.

**Acceptance criteria**

- An operator can distinguish cloud-init, Docker, Compose, and application failures without SSH or public ingress.
- Successful bootstrap proves local Langfuse health and readiness.
- Output contains no generated secret, user data, private address, or internal endpoint.

**Rollback/cleanup:** Disable/remove the observer permission and validation runner after teardown; retain detailed logs only on the instance until it is destroyed.

## T-022 — Compute E2E validation

**Objective:** Prove the private VM lifecycle and running Langfuse Compose stack in CAP.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-021, T-031
**State:** Planned
**Commit/evidence:** —

**Implementation steps**

1. Run read-only preflight for the selected AD, image, shape, and required Flex resources.
2. Apply the Compute example with a unique project tag and verify instance running state, private VNIC, and absence of a public IP.
3. Use T-021 to prove bootstrap completion, healthy containers, and Langfuse health/readiness.
4. Prove required outbound access uses NAT and that unsolicited inbound connectivity is absent.
5. Capture a redacted result matrix and hand off immediately to T-023.

**Files/systems affected:** `tests/end-to-end-local.sh` or a gated live test; Compute example; preflight; private observer; CAP Compute/network resources.

**Tests:** dry-run/local contract tests; one CAP apply/health run; negative no-NAT or unhealthy-container scenario where safe.

**Acceptance criteria**

- The VM is running with no public IP and only expected private networking.
- Cloud-init, Docker, Compose, containers, and both Langfuse endpoints pass.
- Required egress succeeds through NAT while inbound public reachability fails.

**Rollback/cleanup:** Do not retain a failed instance for convenience; capture sanitized diagnostics and proceed to the authorized T-023 failure-path cleanup.

## T-023 — Compute teardown

**Objective:** Verify complete and idempotent cleanup after successful and interrupted/failed applies.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-022
**State:** Planned
**Commit/evidence:** —

**Implementation steps**

1. Inventory instance, attached boot volume, VNIC, and owned network resources by stack and unique tag.
2. Destroy a successful self-network deployment and verify the boot volume and all owned network resources are absent.
3. Exercise a controlled partial failure after some resources exist; reconcile state and destroy safely.
4. Repeat cleanup/inventory to prove idempotence; verify existing-network resources are untouched in override mode.

**Files/systems affected:** Compute example/state; cleanup/recovery helper; CAP Compute, block-volume, VNIC, and network resources.

**Tests:** successful destroy; partial-failure destroy; existing-network non-ownership assertion; repeated zero-inventory check.

**Acceptance criteria**

- No uniquely tagged instance, boot volume, VNIC, or stack-owned network resource remains.
- Existing-network resources remain intact.
- Repeated cleanup is safe and returns zero owned resources.

**Rollback/cleanup:** Cleanup is destructive and must be restricted to the reviewed stack plus unique tag. Stop if ownership signals conflict.

## Initiative acceptance and release

Complete when both networking modes validate, a private VM reaches verified Langfuse health through the approved observer, and successful plus failed-apply teardown leave no owned resources. Any public IP, public management ingress, unobservable bootstrap, secret-bearing output, or ambiguous cleanup ownership blocks release.
