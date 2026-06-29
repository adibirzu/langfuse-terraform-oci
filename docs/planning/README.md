# Langfuse OCI enhancement portfolio

| Field | Value |
| --- | --- |
| Portfolio version | 1.5 |
| Status | Active |
| Last updated | 2026-06-28 |
| Release state | Unreleased |
| Canonical surface | `docs/planning/` |

This portfolio turns the remaining OCI deployment work into implementation-ready initiatives. It covers the active, uncommitted provider/profile/name-limit fixes and cleanup work, then closes the Compute, tenant-readiness, and private OKE lifecycle gaps. Repository documentation is authoritative; OCI identifiers, endpoints, credentials, state, and raw live-environment output must remain outside version control.

## Operating rules

- `Terra (GPT-5.4)` owns high-risk Terraform, OCI, networking, IAM, OKE, state recovery, and live-environment work.
- `Luna (GPT-5.4)` owns tests, documentation, release evidence, task tracking, and reproducible runbooks.
- Terra reviews Luna's infrastructure assertions. Luna reviews Terra's user-facing runbooks and redacted evidence.
- Private-only networking is invariant: no public Kubernetes API, public VM management ingress, or temporary public IP is an acceptable implementation shortcut.
- CAP is the non-production tenant for live validation. Runtime values are supplied outside the repository.
- A task moves to **Done** only when its acceptance criteria pass and redacted evidence is linked from this index. A code change without its required live or automated proof remains **In progress**.
- Dependencies are completion gates. Pre-existing work may already be **In progress** while an upstream cleanup task is open, but it cannot move to **Done** until every dependency is Done.
- Task state values are **Planned**, **In progress**, **Blocked**, and **Done**. Release state remains **Unreleased** until T-042 and T-043 pass.

## Initiatives and milestones

| Order | Initiative | Milestone exit | Status | PRD |
| --- | --- | --- | --- | --- |
| 1 | Release hygiene, security, and governance | Test resources removed; intended diff passes release gates | In progress | [PRD-005](PRD-005-release-hygiene-and-governance.md) |
| 2 | Deployment reliability and provider correctness | Every root resolves intended providers; profile and long-name paths pass | In progress | [PRD-001](PRD-001-deployment-reliability.md) |
| 3 | Compute Docker Compose lifecycle | Private VM reaches verified Langfuse health and destroys cleanly | Planned | [PRD-003](PRD-003-compute-lifecycle.md) |
| 4 | Tenant readiness and installation UX | Read-only preflight emits an actionable pass/fail matrix | Planned | [PRD-004](PRD-004-tenant-readiness.md) |
| 5 | Complete OKE deployment lifecycle | Private OKE application becomes healthy and destroys cleanly | Planned | [PRD-002](PRD-002-oke-lifecycle.md) |

The order is intentional. Cleanup establishes a known baseline, provider correctness prevents false live-test results, Compute proves the smaller private lifecycle, preflight prevents avoidable mutations, and OKE validation closes the most expensive and stateful path last.

## Task register

| ID | Task | Owner / model | Difficulty | Depends on | State | Release state | Acceptance summary |
| --- | --- | --- | --- | --- | --- | --- | --- |
| T-001 | Provider-address alignment | Terra / GPT-5.4 | High | T-041 | In progress | Unreleased | All Terraform roots resolve `oracle/oci`; no legacy lock address remains |
| T-002 | Local profile contract | Terra / GPT-5.4 | Medium | T-001 | In progress | Unreleased | Local explicit profile and Resource Manager/non-config auth both validate |
| T-003 | Long-name portability | Terra / GPT-5.4 | Medium | T-001 | In progress | Unreleased | Maximum supported project name produces valid, unique OCI names |
| T-004 | Regression coverage | Luna / GPT-5.4 | Medium | T-001, T-002, T-003 | In progress | Unreleased | Provider graph, profile propagation, and name limits fail regressions locally |
| T-010 | OKE state recovery/runbook | Terra / GPT-5.4 | High | T-001, T-030 | In progress | Unreleased | Interrupted applies reconcile state and OCI lifecycle before retry |
| T-011 | Private application-stage runner | Terra / GPT-5.4 | High | T-010, T-012 | In progress | Unreleased | Terraform Helm stage reaches private API without public exposure |
| T-012 | Workload Identity authorization | Terra / GPT-5.4 | High | T-030 | In progress | Unreleased | Namespace/service-account mapping writes only required bucket prefixes |
| T-013 | OKE health validation | Luna / GPT-5.4 | High | T-011, T-012, T-031 | Planned | Unreleased | Infrastructure, Helm, dependencies, readiness, and Object Storage writes pass |
| T-014 | OKE teardown validation | Luna / GPT-5.4 | Medium | T-013 | Planned | Unreleased | Ordered destroy leaves no project-tagged resources |
| T-020 | Standalone Compute network | Terra / GPT-5.4 | Medium | T-001, T-003 | In progress | Unreleased | Created-network and existing-network contracts remain private and valid |
| T-021 | Bootstrap observability | Terra / GPT-5.4 | Medium | T-020, T-030 | In progress | Unreleased | Bootstrap and service health are observable through a private path |
| T-022 | Compute E2E validation | Luna / GPT-5.4 | Medium | T-021, T-031 | Planned | Unreleased | Private VM, NAT-only egress, bootstrap, and containers pass |
| T-023 | Compute teardown | Luna / GPT-5.4 | Medium | T-022 | Planned | Unreleased | Success and failed-apply destroy paths leave no tagged resources |
| T-030 | IAM and profile readiness | Terra / GPT-5.4 | Medium | T-002 | In progress | Unreleased | Report distinguishes CLI/provider identity, reachability, and auth blockers |
| T-031 | Capacity/readiness matrix | Terra / GPT-5.4 | High | T-030 | In progress | Unreleased | Selected architecture, AD, OKE/Flex/PostgreSQL/Cache needs are checked |
| T-032 | Actionable remediation | Luna / GPT-5.4 | Medium | T-030, T-031 | In progress | Unreleased | Every failure class points to exact, non-secret corrective action |
| T-033 | Preflight contract tests | Luna / GPT-5.4 | Medium | T-030, T-031, T-032 | In progress | Unreleased | Auth/capacity/profile/no-mutation contracts have automated coverage |
| T-040 | Live-test cleanup and evidence | Terra / GPT-5.4 | High | None | Done | Unreleased | Named diagnostic VCN and current VM/OKE resources are absent, with [redacted proof](evidence/2026-06-29-cap-cleanup.md) |
| T-041 | Temporary-artifact cleanup | Terra / GPT-5.4 | Low | T-040 | Done | Unreleased | Probe roots, transient state references, caches, and accidental lock changes are gone |
| T-042 | Security/release review | Luna / GPT-5.4 | Medium | T-004, T-014, T-023, T-033, T-041 | Planned | Unreleased | Redaction, validation, tests, package, and staged-diff gates pass |
| T-043 | Commit/push/merge handoff | Luna / GPT-5.4 | Low | T-042 | Planned | Unreleased | Conventional commits, summary, tests, and handoff are review-ready |
| T-044 | Portfolio maintenance | Luna / GPT-5.4 | Low | All completed tasks | In progress | Unreleased | Task state, commit, and evidence links stay synchronized |

## Dependency graph

```text
T-040 -> T-041 -> T-001 -> T-002 -> T-030 -> T-031
                    |        |        |        |
                    |        |        |        +-> T-013
                    |        |        +-> T-032 -> T-033
                    |        +-> T-003 -> T-004
                    +-> T-020 -> T-021 -> T-022 -> T-023

T-030 -> T-010 -> T-011 -> T-013 -> T-014
          T-012 ---^----------^

T-004 + T-014 + T-023 + T-033 + T-041 -> T-042 -> T-043
T-044 tracks every state transition and evidence link.
```

T-012 may proceed alongside T-010 after T-030. T-032 may proceed alongside T-031 after the report schema is fixed. Live tasks must not overlap when they contend for the same CAP quota or project tag.

## Release gates and evidence

Evidence must be reproducible and redacted. Store durable summaries under `docs/planning/evidence/` only when a task completes; do not store raw Terraform state, plans, OCI CLI output, kubeconfigs, identifiers, addresses, or credentials. Until evidence exists, use `—` rather than an aspirational link.

| Gate | Required result | Evidence |
| --- | --- | --- |
| Formatting and validation | `terraform fmt -check -recursive`; every root initializes with `-backend=false` and validates | — |
| Unit/integration | `pytest -q tests/test_preflight.py` and `./tests/end-to-end-local.sh` pass | — |
| Package | Resource Manager archive is created and contains no local/runtime artifacts | — |
| Privacy | Generated plans pass `scripts/verify-no-public.sh`; live endpoints remain private | — |
| Security | `scripts/redact-gate.sh` and staged-diff topology/secret checks pass | — |
| Live cleanup | No project-tagged resources or named diagnostic network remain | — |
| Lifecycle | Successful Compute and OKE apply/health/destroy runs are recorded | — |

## Change-control procedure

1. Update the task state here when work begins; record a blocker with the failing gate and owner.
2. Implement and test according to the relevant PRD. Never place live identifiers in a task card or evidence file.
3. Add a redacted evidence summary and link it in the task row when acceptance passes.
4. Record the conventional commit in the PRD task card and this index. Use `—` until a commit exists.
5. T-042 confirms all required evidence; T-043 changes the portfolio release state and prepares the merge handoff.
