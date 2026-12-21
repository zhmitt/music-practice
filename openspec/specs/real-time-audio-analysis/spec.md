# Capability Spec: Real-Time Audio Analysis

## Purpose

Define the intended audio-analysis foundation for pitch, onset, and stability feedback.

## Current State

- Legacy feature specs cover pitch detection and audio capture as separate capabilities.
- The canonical product direction requires real-time microphone capture, onset detection, and pitch/stability analysis for wind-instrument practice.
- The [Swift diagnostic](../../changes/swift-native-audio-foundation/tasks.md) implements capture and pitch analysis. Hardware and real-player validation remain open.

## Requirements

### Requirement: Pitch and onset pipeline

The product MUST eventually provide a microphone-to-feedback pipeline suitable for practice guidance.

#### Scenario: analyzing a played note

- **WHEN** the user plays a note
- **THEN** the system can derive pitch, note identity, and cent deviation quickly enough for live feedback
- **AND** the same audio pipeline can support onset-aware rhythm and session features

### Requirement: Instrument-aware feedback

The analysis layer MUST remain compatible with brass-practice context.

#### Scenario: configuring the instrument

- **WHEN** the user chooses instrument and tuning settings
- **THEN** pitch display and feedback use that context
- **AND** the system keeps concert versus transposed display concerns explicit
- **AND** switching sides of a double horn preserves the written note for the same part and concert target

### Requirement: Evidence for a sustained note

The app MUST distinguish note identity, intonation, stability, audible duration and continuous time within the exercise's target range.

#### Scenario: a steady note outside the target range

- **WHEN** the correct note stays above the exercise tolerance
- **THEN** the learner can finish the attempt and see both the steady pitch and the deviation
- **AND** the app does not credit the interval as time in range

#### Scenario: missing measurements

- **WHEN** two accepted readings are separated by an unsupported gap
- **THEN** the gap cannot contribute to a continuous hold or a claim about the player's performance
