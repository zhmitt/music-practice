# Milestone compatibility

## Requirements

### Requirement: Read-only milestone views
The milestone-sync and milestone-check aliases SHALL delegate to phase-status
and SHALL leave current and historical records unchanged.

#### Scenario: An existing caller requests status
- **WHEN** either alias receives `--change <id> --json`
- **THEN** the result SHALL match the selected record's status
- **AND** no registry, report or session file SHALL be required or written.

#### Scenario: An old caller requests a write
- **WHEN** milestone-sync receives `--summary`
- **THEN** it SHALL refuse the obsolete option and point to the owning record.
