# ToneTrainer

ToneTrainer is a practice companion for brass players that combines guided sessions, real-time pitch and rhythm feedback, and long-term progress tracking.

The repository contains product specifications, mockups and a working application.

- product intent lives in [docs/product-spec.md](docs/product-spec.md)
- interactive direction lives in [mockup/](mockup)
- canonical workflow truth now lives in [AGENTS.md](AGENTS.md), [openspec/](openspec), and [workflow/](workflow)

## What This Repo Contains

- SwiftUI development in [native/](native/README.md) for iPhone, iPad and Mac
- Svelte frontend and Tauri runtime in `frontend/` as the working reference
- product definition for a desktop-first music practice companion
- legacy feature specs for pitch detection, onboarding, sessions, rhythm, progress, and settings
- static mockups for the main app surfaces
- adapter layers for Claude Code, Codex, and Gemini CLI

## Workflow

This repository no longer uses `.specify` as the live workflow system.

Use these canonical surfaces instead:

1. [AGENTS.md](AGENTS.md)
2. [openspec/](openspec)
3. [workflow/](workflow)

Read AGENTS.md and the selected openspec/changes/<id>/tasks.md. Use one
Strand header, Outcome, Acceptance checkboxes, Verification and Next. Keep
the current result and resume action in that record. For an unfinished
handoff include the blocker and use an explicit Workflow-Checkpoint.

Set `change_id` to the owning folder name to inspect its current status.

```bash
make phase CHANGE="$change_id"
make sync
make change-done CHANGE="$change_id"
```

The final command checks declared consistency only. A commit with
`Workflow-Complete: <id>` checks the indexed record. Use `make verify` for
the application checks.

Compatibility wrappers remain in `codex/` and `.claude/commands/`, but they route back to the canonical workflow above.

## Apple development

The first Swift version measures a sustained note and saves an attempt summary.
Its audio diagnostics retain derived measurements locally, without raw recordings.
Physical-device and learner validation remain open. The existing Tauri app still
provides the broader practice flow and retains its own CI and SQLite checks.

On a Mac with Xcode 26 and Swift 6.2 or newer, run
`workflow/scripts/native-verify.sh` to test the package and build unsigned
for iOS Simulator and macOS. See the [current work](openspec/changes/swift-native-audio-foundation/tasks.md).

## Product Direction

The near-term product shape is:

- guided daily practice sessions with clear exercise sequencing
- tone and pitch analysis for wind instruments
- rhythm training with actionable timing feedback
- progress visibility across sessions and weeks
- settings that adapt the experience to instrument, tuning, and practice style

## Current Migration Note

This repo was migrated from a template-heavy `.specify` workflow to the OpenSpec hybrid portfolio standard. Historical `.specify` files remain for reference, but new operational state must not be written there.
