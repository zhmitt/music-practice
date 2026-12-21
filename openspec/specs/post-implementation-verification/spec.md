# Completion consistency and real evidence

## Requirements

### Requirement: One read-only completion check
change-done.sh SHALL read the selected owning tasks.md through the same engine
as phase-status. It SHALL reject unfinished acceptance/tasks, blocking/waiting
state and failed/pending/missing required verification. It SHALL NOT execute tests,
generate evidence or require legacy state files. Exit 0 SHALL be necessary for
a structured Done claim, but actual accepted behavior and required real checks
SHALL also be necessary; textual consistency SHALL NOT certify prose true.

#### Scenario: Strand state conflicts with completion
- **WHEN** a header is malformed, the strand is open, or done conflicts with
  unresolved checks, tasks, acceptance, blockers or the next action
- **THEN** the completion check SHALL reject the record
- **AND** ordinary progress commits SHALL remain independent of completion.

#### Scenario: Missing actual result
- **WHEN** tasks are checked but required verification is pending or absent
- **THEN** completion SHALL fail without modifying any file.

#### Scenario: Completion commit
- **WHEN** a commit explicitly claims completion with Workflow-Complete
- **THEN** the indexed record SHALL be validated once
- **AND** a different worktree record SHALL NOT substitute for indexed evidence.

### Requirement: Preserve the archive guard
A PR moving a change to the archive SHALL pass the existing dedicated
archive evidence check in addition to the shared completion check.

#### Scenario: An archive PR omits its evidence
- **WHEN** the archive move lacks verification.md or a matching report
- **THEN** the source ownership guard SHALL reject that move.
