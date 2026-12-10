# PRD-002: Complete OKE deployment lifecycle

| Field | Value |
| --- | --- |
| Version | 1.2 |
| Status | Planned |
| Release state | Unreleased |
| Initiative owner | Terra (GPT-5.4) |
| Review owner | Luna (GPT-5.4) |

## Goal and scope

Complete a recoverable private OKE lifecycle from infrastructure creation through Helm deployment, health proof, and ordered teardown. The Kubernetes API and application remain private. The initiative supports an in-VCN operator or OCI Resource Manager private endpoint; it does not permit public endpoint exceptions, HMAC Object Storage credentials, or blind resource recreation after an interrupted apply.

## Decisions

- Infrastructure and application remain separate reviewed stages; `deploy_helm_from_terraform` defaults to `false`.
- The supported Terraform Helm stage must run from an explicitly verified private network path. A placeholder `terraform_data` resource is not a runner.
- Recovery begins with Terraform state, Resource Manager job status, OCI resource lifecycle, and work requests. Import/reconcile is preferred over replacement when a resource already exists.
- Langfuse uses OKE Workload Identity for native OCI Object Storage, scoped to the exact namespace, service account, and project bucket.
- Live validation uses a unique project tag and records only redacted counts, states, timestamps, and test outcomes.

## T-010 — OKE state recovery/runbook

**Objective:** Detect and safely reconcile interrupted applies before any retry or recreation.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** High
**Dependencies:** T-001, T-030
**State:** In progress
**Commit/evidence:** `4616a0c`; Helm application stage is fail-closed until a verified private runner is declared. Live runner and recovery validation remain pending.

**Implementation steps**

1. Add a read-only recovery command/runbook that collects stack/job status, Terraform state addresses, drift status, OCI lifecycle states, and relevant work-request states.
2. Classify each resource as absent, creating, active, failed, deleting, or present-but-untracked without exposing identifiers in output.
3. Define decision paths: wait for an active work request, import a matching untracked resource, remove a proven-stale state entry, retry a failed operation, or escalate manual cleanup.
4. Require a fresh plan after reconciliation and block apply when the plan recreates a resource that the inventory still reports as present.

**Files/systems affected:** `scripts/orm-stack.sh`; a focused recovery helper under `scripts/`; `docs/operations.md`; Resource Manager jobs/state and OCI OKE/network work requests.

**Tests:** fixture-driven parser/classification tests; dry-run CLI tests; interrupted-apply CAP rehearsal where safe; fresh plan review proving no duplicate resource.

**Acceptance criteria**

- The operator can distinguish in-progress, failed, and state-drift cases without mutation.
- Every mutation requires an explicit reviewed branch and fresh plan.
- A known existing resource is never blindly recreated.

**Rollback/cleanup:** Recovery tooling defaults to read-only. Abort on unknown states; retain state backups outside version control and reverse only a documented import/state operation.

## T-011 — Private application-stage runner

**Objective:** Run Terraform Helm/Kubernetes providers from a supported private path with `deploy_helm_from_terraform=true`.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** High
**Dependencies:** T-010, T-012
**State:** In progress
**Commit/evidence:** `4616a0c`; a stable `langfuse` service-account input is rendered through supported Helm values. IAM policy and in-pod proof remain pending.

**Implementation steps**

1. Choose and document one supported default: Resource Manager private endpoint attached to the OKE VCN/subnet; retain an in-VCN operator as a supported alternative.
2. Replace or remove the `modules/smoke-runner` placeholder and model the private endpoint/runner inputs, routing, DNS, NSGs, and least-privilege execution identity.
3. Add a pre-apply connectivity check for the private Kubernetes endpoint and fail before enabling Helm when unreachable.
4. Run a separate plan/apply with `deploy_helm_from_terraform=true`; record provider connectivity and Helm release state without kubeconfig or endpoint output.
5. Ensure runner/private-endpoint resources participate in ordered teardown.

**Files/systems affected:** root `main.tf`, `providers.tf`, `variables.tf`; `modules/smoke-runner/*` or a replacement private-runner module; `scripts/orm-stack.sh`; `README.md`; OCI Resource Manager private endpoints, VCN DNS/routing/NSGs.

**Tests:** Terraform validation; generated-plan privacy checks; negative unreachable-endpoint test; CAP plan/apply from the private path; confirm cluster endpoint remains private.

**Acceptance criteria**

- A reviewed Terraform application stage installs the Helm release through a verified private path.
- Unreachable private API fails before Helm mutation with actionable diagnostics.
- No public API endpoint, bastion ingress, kubeconfig, token, or endpoint is introduced into repository output.

**Rollback/cleanup:** Set `deploy_helm_from_terraform=false`, destroy the application-stage release from the same private path, then remove runner/private-endpoint resources only after the release is absent.

## T-012 — Workload Identity authorization

**Objective:** Define and prove least-privilege Object Storage authorization for the Langfuse Kubernetes workload.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** High
**Dependencies:** T-030
**State:** In progress
**Commit/evidence:** `0db4f7f`, `9098b3b`; `scripts/orm-stack.sh recovery` is a stack-ID-gated dry-run by default and requires a fresh plan before retry.

**Implementation steps**

1. Identify the rendered Langfuse web/worker service accounts and make namespace/service-account names explicit, stable inputs where required.
2. Document tenancy policy statements using placeholders and conditions that bind cluster, namespace, service account, and project bucket.
3. Grant only the object operations Langfuse needs for `events/`, `exports/`, and `media/`; separate bucket-management permission from workload data access.
4. Add positive prefix writes/reads and negative cross-bucket or unauthorized-operation checks from the workload identity.

**Files/systems affected:** `modules/langfuse/*`; `modules/iam/*`; Helm values; `docs/security-model.md`; tenant IAM policy maintained outside Terraform when tenancy scope requires it.

**Tests:** rendered Helm service-account assertions; IAM policy lint/redaction; in-pod native OCI Object Storage positive tests; denied access to an unrelated bucket/prefix.

**Acceptance criteria**

- The documented mapping exactly matches the deployed cluster, namespace, and service account.
- Langfuse writes and reads the three required prefixes using Workload Identity.
- The same identity cannot manage buckets or access an unrelated project bucket.

**Rollback/cleanup:** Remove the workload policy after application teardown; delete only validation objects created under the unique test prefix.

## T-013 — OKE health validation

**Objective:** Prove infrastructure, workloads, dependencies, Langfuse readiness, and native Object Storage behavior.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** High
**Dependencies:** T-011, T-012, T-031
**State:** Planned
**Commit/evidence:** —

**Implementation steps**

1. Extend private smoke validation to check cluster and node-pool active states, ready Kubernetes nodes, namespace, and successful Helm release.
2. Check Langfuse web/worker rollout, `/api/public/health?failIfDatabaseUnavailable=true`, `/api/public/ready`, and dependency-specific readiness.
3. Validate PostgreSQL, Valkey/OCI Cache, and ClickHouse according to each selected deployment mode, including StatefulSets/PVCs for in-cluster modes.
4. Create trace/export/media validation objects and prove native OCI Object Storage writes under unique test prefixes.
5. Emit a redacted structured summary and remove validation data.

**Files/systems affected:** `scripts/smoke-private.sh`; `docs/operations.md`; test fixtures; private runner; Kubernetes workloads and project Object Storage bucket.

**Tests:** shell/unit tests for mode branching and redaction; intentional unhealthy dependency; full CAP private smoke run after application apply.

**Acceptance criteria**

- Cluster, node pools, namespace, Helm release, nodes, web, worker, and selected dependencies report healthy.
- Both health endpoints pass and native OCI writes are verified for all required prefixes.
- Failed dependency or storage checks make the validation fail, and evidence contains no topology or secret values.

**Rollback/cleanup:** Delete test traces/objects and stop at the first unsafe condition; preserve application state for diagnosis unless teardown is explicitly authorized.

## T-014 — OKE teardown validation

**Objective:** Prove ordered destroy from a successful OKE deployment leaves no project resources.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-013
**State:** Planned
**Commit/evidence:** —

**Implementation steps**

1. Capture a redacted pre-destroy inventory by unique project tag and logical resource type.
2. Remove Helm/application resources through the private path before infrastructure resources that provide API reachability.
3. Run the explicitly gated Resource Manager destroy and monitor work requests to terminal states.
4. Query project-tagged compute, OKE, network, storage, database/cache, Vault, and runner resources until absent; separately account for retained backup policy if any.
5. Record elapsed stages and zero-resource proof.

**Files/systems affected:** `scripts/orm-stack.sh`; recovery/cleanup helper; `docs/operations.md`; all CAP resources created by the test stack.

**Tests:** dry-run refusal without `ORM_CONFIRM_DESTROY=destroy`; successful live ordered destroy; idempotent second inventory/destroy check.

**Acceptance criteria**

- Helm resources are removed before private API access is dismantled.
- Destroy reaches a terminal successful state and no uniquely tagged resource remains.
- A repeated cleanup check is safe and reports zero resources.

**Rollback/cleanup:** Destroy is irreversible. Abort before execution if tag scope is ambiguous; never broaden cleanup beyond the unique test tag and reviewed stack.

## Initiative acceptance and release

Complete when a private OKE infrastructure stage recovers safely from interruption, a private application stage installs Langfuse, health and native storage checks pass, and ordered destroy leaves zero tagged resources. The release is blocked by any public endpoint, unscoped workload policy, unknown OCI lifecycle state, missing negative authorization proof, or unredacted evidence.
