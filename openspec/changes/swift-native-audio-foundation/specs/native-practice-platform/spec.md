# Capability Spec: Native Practice Platform

## Purpose

Define the first native Apple foundation for ToneTrainer and the evidence required
before wider feature migration begins.

## Requirements

### Requirement: Inspectable incomplete diagnostic runs

The diagnostic UI SHALL persist derived measurements from every listening run
independently of target-hold completion. Each run SHALL include start/end reason,
instrument, route, target and tuning, unsmoothed frame pitch/confidence/signal,
stability, timing and hold progress. Writes SHALL be incremental and bounded,
with an explicit truncation record at the limit. Raw audio SHALL remain absent.
Stopped and interrupted attempts SHALL retain their actual completion status.
The display SHALL update at most four times per second with short smoothing,
while the recording and acceptance logic retain original measurements.
Detected-note cents and target deviation SHALL be distinguishable.

#### Scenario: A player stops before the target is accepted
- **WHEN** a run contains only tentative, wrong-note, or silent measurements and is stopped
- **THEN** its measurements and stop reason remain readable locally
- **AND** a successful two-second target hold is not required for diagnosis

### Requirement: Native Apple runtime

ToneTrainer SHALL provide a SwiftUI application foundation shared across iPhone,
iPad, and macOS without routing core practice behavior through a WebView.

#### Scenario: launching on a supported platform

- **WHEN** the native target launches on iPhone, iPad, or macOS
- **THEN** it uses the same practice-domain and signal-analysis contracts
- **AND** platform-specific UI or audio behavior remains isolated behind explicit
  adapters

### Requirement: Real-time-safe capture boundary

The audio callback SHALL perform bounded capture work and SHALL NOT run
unbounded analysis, persistence, or UI updates.

#### Scenario: receiving microphone buffers

- **WHEN** AVAudioEngine delivers an input buffer
- **THEN** the app transfers a bounded representation to the analysis pipeline
- **AND** pitch, persistence, and learner-state work occurs outside the callback

### Requirement: Confidence-aware listening states

The product SHALL distinguish permission, device, buffering, signal, tentative
pitch, accepted pitch, stable hold, interruption, and failure states.

#### Scenario: hearing an ambiguous brass signal

- **WHEN** the detector receives signal without sufficient pitch confidence
- **THEN** the UI reports signal or tentative pitch without claiming a definite
  target result
- **AND** the attempt does not accumulate false success progress

### Requirement: Instrument and notation separation

The domain SHALL model physical instrument, notation system, display pitch, range,
and tuning as distinct concepts.

#### Scenario: configuring a double-horn learner

- **WHEN** the learner selects a double horn and a preferred notation/display mode
- **THEN** target generation and analysis retain both the physical and written
  context
- **AND** the model does not collapse those choices into a single `horn_bb` flag

### Requirement: Diagnostic Long Tone journey

The first native vertical slice SHALL support a complete Long Tone attempt from
audio setup through descriptive review and local summary persistence.

#### Scenario: completing and repeating a target

- **WHEN** a learner plays and repeats a Long Tone target
- **THEN** the app shows restrained live feedback and a confidence-supported
  observation after each attempt
- **AND** it can compare the attempts without reducing them to an unexplained
  percentage score

### Requirement: Local-first privacy

Microphone audio SHALL be ephemeral by default and practice summaries SHALL remain
usable without an account or network connection.

#### Scenario: ending a practice attempt

- **WHEN** the learner finishes an attempt without opting into recording retention
- **THEN** raw microphone audio is discarded
- **AND** only the documented derived summary may be persisted locally

### Requirement: Multi-layer audio evidence

The native audio foundation SHALL NOT be treated as complete based only on unit
tests or simulator execution.

#### Scenario: verifying the change

- **WHEN** the change reaches completion review
- **THEN** evidence includes synthetic signals, recorded horn fixtures, real Apple
  hardware, and live horn-player use
- **AND** latency, octave errors, interruption recovery, and unsupported routes are
  documented explicitly

### Requirement: Controlled migration

The existing Tauri runtime SHALL remain a reference until native replacement and
data-transition criteria are met.

#### Scenario: a native feature is incomplete

- **WHEN** the native implementation does not yet satisfy the corresponding
  journey and evidence requirements
- **THEN** the existing behavior is not declared replaced
- **AND** no historical Tauri test is represented as native evidence
