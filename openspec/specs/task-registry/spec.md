# Optional task overview

## Requirements

### Requirement: One source for current progress
The owning tasks.md SHALL contain current progress. tasks-sync.sh MAY derive a
read-only overview; it SHALL NOT maintain another canonical file or gate
save/delivery on a stale registry. Historical registry files remain history.

#### Scenario: Registry file is absent or stale
- **WHEN** status or an ordinary save is requested
- **THEN** the record/derived view SHALL remain usable without synchronization.
