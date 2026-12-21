# Capability Spec: Practice Companion Foundation

## Purpose

Describe the core product promise for ToneTrainer as a guided practice companion.

## Current State

- The [product concept](../../../docs/product-spec.md) and [milestones](../../../workflow/state/roadmap.md) define the horn-first learning experience.
- The [native diagnostic](../../changes/swift-native-audio-foundation/tasks.md) still needs device and learner validation. The desktop app and mockups provide reference behavior.

## Requirements

### Requirement: Guided practice framing

The product MUST position itself as a calm, structured practice companion rather than a gamified lesson app.

#### Scenario: planning the daily experience

- **WHEN** the user opens the home view
- **THEN** the product offers one useful practice action even without history
- **AND** a personalized suggestion explains which comparable attempts support it
- **AND** the UX avoids punitive scoring as the main motivational device

### Requirement: Multi-persona support

The product MUST support young learners and adult returners from the same core interaction model.

#### Scenario: presenting feedback

- **WHEN** the app presents pitch, rhythm, or progress feedback
- **THEN** the feedback is concrete enough for analytical adults
- **AND** simple enough for teacher-guided younger players
