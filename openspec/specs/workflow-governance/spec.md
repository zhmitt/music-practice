# Capability Spec: Workflow Governance

## Purpose

Define the canonical workflow contract for this repository.

## Current State

- `AGENTS.md`, `openspec/`, and `workflow/` are the only canonical workflow layers.
- `.claude/`, `.codex/`, `.gemini/`, `CLAUDE.md`, `CODEX.md`, and `GEMINI.md` are adapters only.
- `.specify/` remains as frozen legacy reference and must not receive new operational writes.

## Requirements

### Requirement: Spec-first development

Non-trivial product and implementation work MUST start from an OpenSpec change.

#### Scenario: starting new work

- **WHEN** a change goes beyond a trivial edit
- **THEN** work starts in `openspec/changes/<change-id>/`
- **AND** the repo does not re-activate `.specify/specs/` as the live feature workflow

### Requirement: Tool-neutral repo truth

The repository MUST keep one workflow truth for Claude Code, Codex, and Gemini CLI.

#### Scenario: using native tool features

- **WHEN** a tool uses commands, subagents, prompts, or hooks
- **THEN** those accelerators operate against `AGENTS.md`, `openspec/`, and `workflow/`
- **AND** they do not invent tool-local lifecycle state

### Requirement: One owning record
Every strand including a small fix or release SHALL use one tasks.md with the
Strand header, Outcome, Acceptance checkboxes, Verification and Next. Scope,
Tasks and design material are optional. An unfinished handoff requires Blocker.
The header describes the work. Project describes a separate lifecycle.
Older records remain readable and adopt the header on their next owned update.

#### Scenario: Ordinary progress
- **WHEN** a coherent slice is saved
- **THEN** cheap staged safety checks SHALL apply
- **AND** no proposal/design/verification/report/status/registry/NEXT bundle,
  role telemetry, full suite or completion approval SHALL be inferred.

### Requirement: Actual evidence and effect gates
The integration owner SHALL verify agreed behavior on the exact relevant
candidate, reuse unchanged valid results and retain applicable independent
review, positive/negative evidence, target/authority/integrity/recovery controls.
Production, IAM/secrets, real payment, public communication, irreversible work,
new/unbounded cost, scope expansion and push/merge SHALL require explicit authority.
Native controls and product-specific professional/legal rules SHALL remain binding.

#### Scenario: Documentation changes without runtime dependency change
- **WHEN** only a supporting description changes
- **THEN** valid unchanged behavior evidence MAY be reused
- **AND** time/identity-bound and changed-dependency checks SHALL still apply.

### Requirement: Exact ownership and continuation
Main SHALL own integration and the shared index. Parallel writes SHALL have
disjoint files/resources. Existing dirty/staged work and pending operations SHALL
be preserved. Wait/parked work SHALL NOT freeze unrelated product delivery.

#### Scenario: External operation ends
- **WHEN** its single quiet bounded observer returns a terminal result
- **THEN** the continuation owner SHALL perform the authorized next action or
  record the exact blocker and resume trigger
- **AND** monitor termination SHALL NOT imply accepted delivery.

### Requirement: Smallest causal scope
New findings SHALL default to follow-up unless causally necessary for current
acceptance or concrete safety. A material reset SHALL replace superseded scope
in the owning record without another critical path or mandatory reset platform.

#### Scenario: Repeated unsuccessful approach
- **WHEN** two approaches fail, two unplanned fixes occur or three commits bring
  no acceptance progress
- **THEN** the owner SHALL reconsider the simplest path before adding machinery.
