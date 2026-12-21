# CLAUDE.md

Claude Code is supported here, but this file is only a thin adapter.

Use these canonical sources first:

1. [AGENTS.md](AGENTS.md)
2. [openspec/](openspec)
3. [workflow/](workflow)

Claude-native accelerators are welcome:

- slash commands
- subagents with separate context windows
- hooks

They must operate against the shared repo truth above and must not create new operational state in `.specify/`.

If you encounter template placeholders or initializer-era docs, treat them as legacy seed material rather than as canonical workflow instructions.

## Completion

Use actual connected-entrypoint evidence and applicable product/effect checks. The read-only change-done helper is optional; explicit Workflow-Complete commits check their indexed record without a prior manual call. Ordinary saves never imply completion. The Bash Git-bypass safety guard remains active.

Read AGENTS.md and the selected openspec/changes/<id>/tasks.md. Use one
Strand header, Outcome, Acceptance checkboxes, Verification and Next. Keep
the current result and resume action in that record. For an unfinished
handoff include the blocker and use an explicit Workflow-Checkpoint.
