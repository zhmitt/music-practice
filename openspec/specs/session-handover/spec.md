# Durable handoff

## Requirements

### Requirement: Preserve exact resumable work once
A durable incomplete-work handoff SHALL preserve the actual candidate/artifact,
results/blocker, open gates, owner and exact next action in the staged owning
record with Workflow-Checkpoint intent. It SHALL NOT establish Done or require
verification/report/status/NEXT/registry bundles. Exact external operation and
consumed permissions SHALL survive handoff unchanged.

#### Scenario: Unfinished work is handed over
- **WHEN** an owned incomplete record has honest results and exact resume state
- **THEN** the checkpoint path SHALL accept preservation without requiring all
  acceptance to pass
- **AND** actual source/safety/ownership checks SHALL remain operative.

### Requirement: Session display is read-only
session-close.sh SHALL offer optional display and SHALL NOT manufacture state.

#### Scenario: Another tool resumes
- **WHEN** another tool reads the owning record and exact preserved candidate
- **THEN** it SHALL be able to resume without tool-local role logs or hidden state.
