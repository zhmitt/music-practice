# Capability Spec: Guided Practice Experiences

## Purpose

Capture the intended exercise surfaces that turn audio analysis into useful practice workflows.

## Current State

- The desktop app provides a reference for guided and free practice. The native app currently supports a diagnostic long tone.
- The [roadmap](../../../workflow/state/roadmap.md) sequences the first learner exercise, free playing, personal review and work on a passage.

## Requirements

### Requirement: Session-led practice

The product MUST support a structured practice session flow with clear steps and goals.

#### Scenario: starting a guided session

- **WHEN** the user starts today's session
- **THEN** the app guides a first attempt, one focused adjustment and a return to the original task
- **AND** the learner can estimate their pitch before feedback and repeat without live pitch guidance
- **AND** progress comparisons use equivalent tasks and assistance, excluding skipped or unsupported attempts

### Requirement: Free-form practice modes

The product MUST also support free-form exploration outside guided sessions.

#### Scenario: entering tone or rhythm practice

- **WHEN** the user plays without a score or target
- **THEN** the app may offer a repeated passage for confirmation without declaring a wrong note
- **AND** a rejected suggestion leaves the practice profile unchanged

### Requirement: Progress and settings support the practice loop

The product MUST expose progress trends and configurable preferences that shape practice meaningfully.

#### Scenario: reviewing or adjusting practice

- **WHEN** the user reviews their practice history
- **THEN** they can inspect the attempts behind a trend and distinguish missing evidence from measured performance
- **AND** they can adjust instrument, tuning, audio, and display preferences without breaking continuity
