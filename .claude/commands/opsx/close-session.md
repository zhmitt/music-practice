---
name: opsx-close-session
description: Close the current session with deterministic state updates.
category: workflow
tags: [session, handover, workflow]
---

Read AGENTS.md. If a handoff or wait needs durable resume state, update the
owning tasks.md with exact candidate/preservation reference, result/blocker,
Open gates, owner and Next action. Preserve incomplete work with the explicit
Workflow-Checkpoint trailer when applicable; no six-file bundle. The optional
workflow/scripts/session-close.sh display writes no state and is not a prerequisite.
Do not cancel operations or claim unattended continuation after runtime stop.
