---
name: opsx-verify
description: Verify that an active change has enough evidence to be considered complete.
category: workflow
tags: [verification, post-implementation, quality]
---

Read AGENTS.md and the selected owning tasks.md. Check actual acceptance,
connected callers and relevant positive/negative contracts on the exact candidate.
Reuse valid unchanged evidence; retain applicable independent review and effect
gates. Record actual commands/results and limits in that same record.
workflow/scripts/change-done.sh --change <id> is an optional consistency check;
Workflow-Complete commits check the indexed record without a prior manual call.
Neither proves evidence sufficient. Pending CI/runtime/review remains pending.
No extra verification/report/status/registry files are required.
