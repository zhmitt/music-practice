---
name: workflow-status
description: Inspect canonical workflow status from shared repository artifacts.
---

Read AGENTS.md and run workflow/scripts/phase-status.sh --change <id> for the
selected owning record. Use --all only for an explicit overview. Status is read-only;
no registry freshness, history scan, scaffolding or tool-local state is required.
Report actual acceptance, evidence limits, blocker and next action.
