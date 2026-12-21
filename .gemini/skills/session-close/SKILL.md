---
name: session-close
description: Review the owning tasks.md and preserve unfinished work when a handoff needs it.
---

Read AGENTS.md. If a handoff or wait needs durable resume state, update the
owning tasks.md with exact candidate/preservation reference, result/blocker,
Open gates, owner and Next action. Preserve incomplete work with the explicit
Workflow-Checkpoint trailer when applicable; no six-file bundle. The optional
workflow/scripts/session-close.sh display writes no state and is not a prerequisite.
Do not cancel operations or claim unattended continuation after runtime stop.
