# PRD-005: Release hygiene, security, and portfolio governance

| Field | Value |
| --- | --- |
| Version | 1.5 |
| Status | In progress |
| Release state | Unreleased |
| Initiative owner | Luna (GPT-5.4) |
| Live cleanup owner | Terra (GPT-5.4) |

## Goal and scope

Establish a clean, redacted, traceable release baseline. This initiative removes current CAP test resources and temporary local artifacts, validates intended changes, prepares a conventional commit/merge handoff, and keeps this portfolio synchronized. It does not authorize cleanup by broad tenancy search or ownership guesswork, and it does not authorize commit, push, or merge until T-042 passes.

## Decisions

- Cleanup scope is the named diagnostic VCN plus resources proven to belong to current VM/OKE tests by reviewed stack, state, and unique tags. Ambiguous resources stop cleanup.
- Live identifiers and raw CLI output stay in local-only evidence. Committed evidence records redacted resource types, counts, terminal states, commands/tests, and timestamps.
- Existing worktree changes belong to the active effort. T-041 removes only artifacts proven temporary or unintended.
- The staged diff is the security boundary for release; untracked files and generated archives are also inspected before handoff.

## T-040 — Live-test cleanup and evidence

**Objective:** Remove the named diagnostic VCN and all current VM/OKE test resources, then prove zero remaining owned resources.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** High
**Dependencies:** None
**State:** Done
**Commit/evidence:** [Redacted CAP cleanup evidence](evidence/2026-06-29-cap-cleanup.md); Resource Manager destroy reached `SUCCEEDED` and final tag-scoped inventories returned zero active owned resources.

**Implementation steps**

1. Build a read-only inventory from relevant Terraform/Resource Manager state, project tags, resource relationships, and the explicitly named diagnostic VCN.
2. Redact identifiers before display or evidence capture; classify resources and active OCI work requests.
3. Destroy through the owning stack/state where possible, respecting application-before-private-access and dependent-before-network ordering.
4. For orphaned resources, require matching ownership evidence and an explicit reviewed delete action; wait for terminal lifecycle states.
5. Repeat inventory across Compute, boot volumes/VNICs, OKE, load balancers, network, database/cache, Vault, Object Storage, and Resource Manager; record zero counts.

**Files/systems affected:** local Terraform state and Resource Manager jobs; CAP resources owned by current tests; `docs/planning/evidence/` only after proof is sanitized.

**Tests:** dry-run inventory; ownership/tag cross-check; terminal work-request checks; repeated zero-resource inventory; redaction gate on evidence.

**Acceptance criteria**

- The named diagnostic VCN is absent.
- No resource proven to belong to current VM/OKE tests remains, including detached/implicit dependencies.
- Committed evidence contains only redacted types, counts, terminal outcomes, and timestamps; unrelated CAP resources are untouched.

**Rollback/cleanup:** Destruction is irreversible. Stop when state, tag, and relationship evidence disagree. Never widen scope to make a zero count pass.

## T-041 — Temporary-artifact cleanup

**Objective:** Remove local diagnostic roots, transient state references, caches, and unintended lockfile changes while preserving intended fixes.

**Owner/model:** Terra / GPT-5.4
**Difficulty:** Low
**Dependencies:** T-040
**State:** Done
**Commit/evidence:** The provider probe was removed after the diagnostic VCN was proven absent and ownership cleanup completed.

**Implementation steps**

1. Classify every modified/untracked path as intended source, intended documentation, local runtime data, generated cache/archive, diagnostic probe, or ambiguous.
2. Remove `.tmp-provider-probe/` and equivalent probes only after their findings are represented by permanent tests.
3. Remove `.terraform/`, plans, state, logs, runtime variables, and package artifacts from the release surface; update ignore rules only if a repeatable gap exists.
4. Restore lockfiles only when their changes are generated/unintended; retain reviewed canonical provider updates.
5. Re-run `git status` and inspect the complete diff for unrelated changes.

**Files/systems affected:** current worktree; `.tmp-provider-probe/`; generated Terraform/package files; intentional lockfiles and ignore rules.

**Tests:** `git status --short`; generated-artifact and sensitive-file search; provider regression suite after removing probes; package content listing.

**Acceptance criteria**

- No temporary probe, state, plan, cache, runtime variables, logs, or unintended archive remains in the worktree or package.
- Intended provider/profile/name-limit/test changes remain intact.
- Every remaining modification is explainable by a portfolio task.

**Rollback/cleanup:** Do not delete ambiguous or user-authored changes. Move classification back to review and ask for ownership if provenance cannot be established.

## T-042 — Security/release review

**Objective:** Run all release gates against the intended and staged change set and resolve critical/high findings.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Medium
**Dependencies:** T-004, T-014, T-023, T-033, T-041
**State:** Planned
**Commit/evidence:** —

**Implementation steps**

1. Review the full diff for hardcoded secrets, topology, unsafe defaults, overly broad IAM, public access, destructive scope, and error leakage.
2. Run formatting, every-root initialization/validation, preflight tests with coverage, local E2E, Resource Manager package validation, and public-network plan checks.
3. Run `scripts/redact-gate.sh`, then staged-diff checks for OCIDs, internal/public infrastructure IP patterns, namespaces/domain IDs, fingerprints, tokens, and personal paths/emails.
4. Inspect untracked files and archive contents, not only Git-tracked content.
5. Fix critical/high issues and rerun the complete affected gate set; link sanitized evidence.

**Files/systems affected:** entire intended diff and staged index; generated Resource Manager archive; all validation scripts and tests.

**Tests:** all gates listed in the portfolio index; focused security-negative fixtures where practical; clean staged-diff scan.

**Acceptance criteria**

- Formatting, validation, unit/integration/E2E, package, privacy, and redaction gates pass.
- No secret, credential, OCI identifier, internal topology, personal path/email, or unsafe IAM/public-access change is staged.
- No unresolved critical/high correctness or security finding remains.

**Rollback/cleanup:** Unstage or revert only the offending intended change after preserving user work; delete generated archives/test data and repeat all impacted gates.

## T-043 — Commit/push/merge handoff

**Objective:** Produce reviewable conventional commits and a complete, push/merge-ready release handoff.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Low
**Dependencies:** T-042
**State:** Planned
**Commit/evidence:** —

**Implementation steps**

1. Group the intended diff into coherent conventional commits without mixing generated or unrelated changes.
2. Re-run the staged redaction/topology gate immediately before each commit and inspect the resulting commit diff.
3. Draft the release/PR summary with initiative outcomes, architecture/security notes, live lifecycle evidence, test plan/results, rollback notes, and known follow-ups.
4. Record commit hashes and evidence links in this portfolio.
5. Push with upstream tracking and merge only when explicitly authorized and required checks pass.

**Files/systems affected:** Git index/history; remote branch/PR only after authorization; portfolio task metadata.

**Tests:** staged gates before commit; post-commit `git show --check`; branch status and required CI checks before merge.

**Acceptance criteria**

- Commits use `<type>: <description>` and each has a coherent reviewed scope.
- The handoff includes summary, test evidence, security/privacy statement, rollback guidance, and remaining risks.
- Branch is push/merge-ready with no unintended worktree content; no external mutation occurs without authorization.

**Rollback/cleanup:** Before push, amend/rebuild only with approval and without discarding user work. After push, use a reviewed corrective commit unless a confirmed secret/topology leak requires history rewriting.

## T-044 — Portfolio maintenance

**Objective:** Keep task state, dependencies, commits, and evidence synchronized with implementation reality.

**Owner/model:** Luna / GPT-5.4
**Difficulty:** Low
**Dependencies:** Every task as it completes
**State:** In progress
**Commit/evidence:** `4c181ac`, `f9a918d`; task records updated with `c56bcd6`, `37fd866`, `1b89818`, `4616a0c`, `04b6cab`, `1d666dc`, `0db4f7f`, `9098b3b`, `cb29f8f`, and `d807876`.

**Implementation steps**

1. Update the index and owning PRD in the same change that starts, blocks, or completes a task.
2. Add redacted evidence and commit links only after the referenced artifact exists.
3. Validate task IDs, dependency links, owner/model, difficulty, state, acceptance, and rollback fields mechanically.
4. Increment document versions for material scope/decision changes and record the reason in Git history.
5. At release, reconcile initiative status, task register, evidence table, and release state.

**Files/systems affected:** `docs/planning/README.md`; all `docs/planning/PRD-*.md`; redacted `docs/planning/evidence/` summaries.

**Tests:** Markdown link check; task-ID parity between index and PRDs; required-field lint; final reader review for ambiguity and contradictions.

**Acceptance criteria**

- Every task appears once in the index and once in its PRD with matching owner, difficulty, dependencies, and state.
- Every Done task links a real commit and required redacted test/live evidence.
- Initiative and release states agree with their gates.

**Rollback/cleanup:** Correct metadata in the same branch; never mark a task Done or fabricate a link to compensate for missing evidence.

## Initiative acceptance and release

Complete when owned live resources and temporary artifacts are absent, all release gates pass, the handoff is review-ready, and task metadata links actual commits and evidence. Push/merge is a separate authorized action. A dirty unexplained worktree, ambiguous live ownership, missing lifecycle evidence, or sensitive staged content blocks release.
