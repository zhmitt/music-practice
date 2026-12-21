# ToneTrainer

ToneTrainer helps horn players hear a difference in their playing, try one focused exercise and check their progress without live pitch guidance.

The repository contains product specifications, mockups and a working application.

- [Produktkonzept · acht Superpowers](docs/product-spec.md)
- [Umsetzungsplan · fünf Meilensteine](workflow/state/roadmap.md)
- [Earlier desktop concept](docs/product-spec-v0.1.md) and [mockups](mockup/)
- canonical workflow truth now lives in [AGENTS.md](AGENTS.md), [openspec/](openspec), and [workflow/](workflow)

## What This Repo Contains

- SwiftUI development in [native/](native/README.md) for iPhone, iPad and Mac
- Svelte frontend and Tauri runtime in `frontend/` as the working reference
- an iPad-first guided exercise for young learners and adult returners as the first product goal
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

The first milestone establishes reliable horn notation and evidence for a sustained
note. The first learner pilot then combines a reference tone, two comparable
attempts, one focused change and self-assessment in five minutes. Later milestones
extend that loop to intervals, personal practice history and passages from a player's own music.

## Current Migration Note

This repo was migrated from a template-heavy `.specify` workflow to the OpenSpec hybrid portfolio standard. Historical `.specify` files remain for reference, but new operational state must not be written there.
