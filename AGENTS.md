# AGENTS.md - OpenSpec Hybrid Workflow

This repository uses an OpenSpec-first hybrid workflow.

# Shared delivery contract

Help users achieve a useful outcome with little supervision, sustainable cost and
software they can maintain. Codex, Claude Code and Gemini CLI share this contract.
Derived applications retain their own product, legal and safety obligations.

## Decisions

- **Product value.** Understand the user's problem. For significant changes name
  the expected benefit in Outcome. Use existing feedback when available.
- **Autonomy.** Choose routine technical details, fix failures and continue
  authorized work. For a human decision give a recommendation and consequences.
- **Simplicity.** Check existing capabilities first. Choose the smallest solution
  that satisfies the agreed outcome. Treat unrelated findings as follow-ups.
- **Quality.** Demonstrate behavior through real callers on the relevant candidate.
- **Efficiency.** Run prerequisites first, independent checks in parallel and
  reuse valid evidence until its inputs or required conditions change.
- **Maintainability.** Prefer understandable code, shared business rules and
  existing dependencies. Consider operating cost before adding infrastructure.
- **Safety.** Keep explicit authority and recovery at the actual effect boundary.
- **Learning.** Fix recurring causes in existing code or tests. Keep a shared rule
  only for a concrete risk or demonstrated benefit. Evaluate changes using available
  time, rework, human intervention, cost and defect evidence. No routine reports.

## Ownership and delivery

At startup read the [checkout rules](workflow/procedures/execution-ownership.md#starting-and-closing-a-checkout)
and selected record once. Verify physical root, loaded instructions, branch,
HEAD, index and dirty ownership. Fetch origin and compare upstream. Report unavailable
checks or behind/diverged main before writing. Never build on a diverged base.

Main owns outcome, integration and the shared index. Preserve others' work and
stage only owned changes. Use scoped native workers when parallelism, expertise
or independent judgment helps. Serialize overlapping writes. Continue after results,
including authorized recovery. Keep one bounded observer for external operations.
Recurring monitoring requires explicit request. Never assume a stopped runtime resumes.

Develop a small slice and run focused checks. Before expensive jobs or release
handoff, verify real invocation, interpreter, configuration, access, capability
and failure propagation through the actual environment's read-only paths.
Stop dependent work on failure. After two failed approaches, two unplanned
fixes or three commits without acceptance progress, reconsider the simplest path.
Only active writers reserve resources. Maintenance blocks delivery only for
actual resource conflicts or recovery dependencies.

Integrate the exact candidate against acceptance and affected contracts. Exercise
relevant positive and negative journeys and obtain independent review for concrete
consequential risks. Verify target, authority, bounded execution, recovery and
actual user outcome for releases. Respect product, privacy, integrity and native
controls, time-bound approvals and consumed permissions.

## Authority

Act only within user scope, repository policy and available capability. Production,
IAM/secrets/permissions, real payments, public communication, irreversible deletion,
new or unbounded cost, material scope expansion and push/merge require explicit
authority. A non-production grant covers only its named target and actions.
Reuse valid decisions. Never bypass denial. Continue independent authorized work.

## File-based project overview

Each work strand including small fixes and releases owns one
`openspec/changes/<id>/tasks.md`. Reuse it across chats. Follow the
[Strand and Project format](workflow/procedures/execution-ownership.md#file-based-project-overview).
Use one `Strand:` header. The four required sections are Outcome, Acceptance checkboxes,
Verification with observed results and limits, and Next. Add Scope, Tasks or
decisions when useful. Update at results, blockers, questions and handoffs.
Replace obsolete plans and link history. Keep project lifecycle separate.

Set `done` only after actual acceptance. Required pending CI, runtime or review
keeps work open. A commit saves progress. Only explicit `Workflow-Complete: <id>`
checks the indexed record for completion consistency. It cannot certify evidence.
For PRs, record available approvals and local checks before the first push.
Use the PR's checks as the CI evidence for the exact candidate and keep its link
in the existing record. After the authorized merge and any remaining acceptance
checks, close the same record and save that update with ordinary work. Follow any
explicit project requirement for a pre-merge completion record.
For a durable unfinished handoff stage the record with exact candidate, results,
Blocker, open gates, owner and resume action under `Workflow-Checkpoint: <id>`.
Before handoff report local-only commits and resolve push authority or record
why they remain local. Preserve unique work and confirm cleanup authority.
Apply storage rules to build peaks, terminal handoff and authorized maintenance,
including project-owned Codex artifacts. Avoid routine cross-session messages.

## Read when relevant

- [Integration and external waits](workflow/procedures/execution-ownership.md)
- [Worker dispatch](workflow/procedures/delegation.md)
- [External effects and capability gaps](workflow/procedures/authority.md)
- [Builds, storage, handoff and cleanup](workflow/procedures/preservation.md)
- [Verification, hooks and archival](workflow/procedures/verification.md)
- [Scope changes and release evidence](workflow/procedures/scope.md)
- [Adapters and adoption](workflow/procedures/adapters.md)
- [Optional tools](docs/tool-candidates.md) only for a matching need. Listing grants no installation or rollout authority.

## Product-Specific Constraints

- ToneTrainer is a practice companion, not a teacher replacement.
- Feedback should stay descriptive and confidence-oriented, not punitive or gamified.
- Pitch, rhythm, and progress features must work for young learners and returning adults, not only advanced musicians.
- Keep SwiftUI development in native/ separate from the Svelte and Tauri reference in frontend/. Report working behavior and open hardware tests separately.
- Use workflow/scripts/native-verify.sh for Apple verification. Keep raw recordings and device-specific diagnostics local.

## Pull requests and archives

Include exactly one `OpenSpec-Change: <id>` line in the PR body. Keep the
existing source ownership and native build checks. The optional move into
the archive has its own [evidence check](workflow/scripts/archive-evidence-check.py).
It requires the archived verification.md and one matching report under
workflow/state/reports. Ordinary progress and completion use tasks.md.
