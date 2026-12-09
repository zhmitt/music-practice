# Tool adapters and starter adoption

Goal: every tool and actual working lane follows the same delivery contract.

Codex skills, Claude commands/hooks, Gemini commands/skills/agents and optional
prompt sources reference AGENTS.md and the owning tasks.md. They must not invent
another lifecycle or mandatory artifact. No automatic prepare/sync/check on each
edit, compulsory role telemetry, opt-in legacy validator or parallel process.

The existing entrypoints are selected individually, never run as a ritual chain:

- phase-status.sh --change <id>: read the selected record; --all is an explicit overview.
- change-done.sh --change <id>: optional read-only record consistency check; explicit completion commits invoke it.
- checkpoint-commit-check.sh: validate a staged owning record for an explicit incomplete handoff.
- tasks-sync.sh / session-close.sh: optional derived display, not state synchronization.

Retired preparation/milestone entrypoints may point to this same path; they must
not retain the previous multi-file lifecycle. Historical state stays readable.

For downstream adoption verify each actual cwd/HEAD, dirty/index ownership,
effective hook files (not merely hookspath), adapters and loaded instructions.
Prepare one coherent cutover from a reviewed exact upstream commit, replacing old
entrypoints. Preserve app-specific acceptance/effect gates and unrelated dirty
work. Coordinate active owners so product work and in-flight operations continue
safely; a governance update never reauthorizes a consumed lease/retry/deployment.
No global rebase, process freeze or runtime restart is implied.

For a new application customize product/configuration and actual checks with
existing tooling. Keep this template product-agnostic and update shared rules
here first. Optional global prompts are generated from versioned repo sources;
never silently install global hooks/prompts as part of repository adoption.
