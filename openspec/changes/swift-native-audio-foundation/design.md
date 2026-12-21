# Design: Swift Native Audio Foundation

## Product architecture

The native rebuild is organized around a learner practice loop rather than a
collection of tools:

1. Prepare — choose time and focus; confirm listening state.
2. Play — show one musical target with restrained live feedback.
3. Understand — summarize descriptive observations after an attempt.
4. Repeat — offer one explainable next action.
5. Remember — persist a compact attempt/session summary.

The first vertical slice applies the loop to a Long Tone. Tone Lab, Rhythm,
adaptive sessions, repertoire, and teacher handover follow only after the same
loop is reliable on real devices.

## Target platforms

| Platform | Role | Initial layout |
|---|---|---|
| iPhone | portable daily companion | single-column, portrait and landscape |
| iPad | primary music-stand experience | large-target landscape, adaptable split layout |
| macOS | home/studio companion | resizable window, keyboard support |

Apple Watch, visionOS, Android, Windows, and Linux are outside this change.

## Deployment baseline

- iOS 18.0
- iPadOS 18.0
- macOS 15.0
- Swift language mode 6 with strict concurrency checking

The baseline intentionally supports recent but not current-year-only Apple
hardware while allowing the native rebuild to use modern SwiftUI, Observation,
SwiftData, and concurrency APIs. It is a product baseline, not a claim that the
application already builds for those targets.

Local proposal evidence:

- Xcode 26.6, build 17F113
- Apple Swift 6.3.3
- installed iOS/iPadOS Simulator and device SDK 26.5
- installed macOS SDK 26.5

## Module boundaries

```text
native/
  ToneTrainer.xcworkspace
  ToneTrainer.xcodeproj
  Apps/
    ToneTrainer/
  Packages/
    PracticeDomain/
    InstrumentProfiles/
    AudioEngine/
    SignalAnalysis/
    PracticeEngine/
    Persistence/
    DesignSystem/
  Tests/
    Fixtures/
      Synthetic/
      RecordedHorn/
```

The workspace contains two thin build targets sharing the same SwiftUI composition:

- `ToneTrainer` supports iPhone and iPad.
- `ToneTrainerMac` supports native macOS and owns macOS-specific entitlements.

The seven architectural modules are targets inside one local Swift package rather
than seven independent packages. This keeps boundaries enforceable without adding
seven manifests and dependency graphs.

### PracticeDomain

Pure Swift value types and protocols for instruments, notation, exercises,
attempts, sessions, observations, and recommendations. It must not import SwiftUI,
AVFoundation, SwiftData, or platform UI frameworks.

### InstrumentProfiles

Explicitly separates:

- physical instrument
- active side/valve configuration where applicable
- written notation system
- concert versus notated display
- comfortable and extended practice registers
- reference tuning

This avoids carrying the old `horn_bb` ambiguity into the new architecture.

### AudioEngine

Owns AVAudioSession where available, AVAudioEngine, capture format negotiation,
route/interruption handling, and a bounded sample stream. No UI code performs
audio ownership or lifecycle calls directly.

### SignalAnalysis

Consumes normalized mono samples and emits timestamped analysis frames:

- signal level and clipping
- tentative and accepted pitch
- confidence
- cent deviation
- onset
- stability over a defined time window

The initial pitch detector may port the verified YIN behavior, but Accelerate/vDSP
and alternative estimators are evaluated by measurements rather than assumed to
be superior.

### PracticeEngine

Owns the Setup/Ready/Running/Review state machine and Long Tone attempt semantics.
Analysis frames are evidence; the engine decides when an attempt begins, when a
stable hold is achieved, and which learner-facing observation is justified.

### Persistence

Uses a repository boundary so the vertical slice can begin with an in-memory
implementation and add SwiftData without coupling domain tests to storage.
Persisted records contain derived summaries, schema version, analysis version,
instrument context, and timestamps. Raw microphone audio is not retained by
default.

### DesignSystem

Provides semantic color, typography, spacing, charts, note targets, confidence
states, accessibility behavior, and adaptive layouts. Feedback cannot rely on
color alone.

## Concurrency model

- audio capture runs on the real-time callback supplied by AVAudioEngine
- the callback performs bounded copying only; it does not run pitch analysis,
  allocate unbounded memory, persist data, or update SwiftUI
- a dedicated analysis service consumes buffered frames
- UI-facing state is isolated to the main actor
- session ownership is explicit and cancellation-safe
- every emitted frame carries a monotonic timestamp and analysis generation so
  stale samples can be rejected after restart or route change

## Confidence model

The product distinguishes:

1. permission unavailable
2. no input device
3. buffering
4. no usable signal
5. signal with low-confidence pitch
6. tentative pitch
7. accepted pitch
8. stable target hold
9. interrupted or failed

The UI never turns a low-confidence frame into a definite note or progress claim.

## First vertical slice

The diagnostic Long Tone path proves:

1. permission request and recovery
2. active route and sample format visibility
3. signal and clipping response
4. tentative versus accepted pitch
5. target note in name, notation, or hybrid form
6. cent and stability feedback while playing
7. attempt review using descriptive language
8. repeat comparison
9. local summary persistence
10. clean stop, interruption, background, and restart behavior

This is an engineering and product diagnostic surface, not the final visual design.

## Migration policy

### Reuse as requirements or fixtures

- learner story model and supportive language
- Bb/F/double-horn pedagogy and note pools after review
- note mapping and transposition tests
- YIN known-tone fixtures and detector thresholds as baselines
- session-state and persistence failure cases
- existing DE/EN terminology

### Rebuild natively

- navigation and adaptive layouts
- permission and audio routing
- capture lifecycle
- persistence
- localization
- accessibility
- charts and note rendering
- session coordination

### Do not carry forward automatically

- Tauri IPC DTOs
- WebView lifecycle workarounds
- CSS breakpoint assumptions
- localStorage behavior
- opaque percentage scores
- teacher surfaces in the learner navigation

## Master roadmap after this change

1. Native audio foundation and Long Tone diagnostic slice
2. Production Long Tone journey and Register Map
3. Tone Lab: free play, drone, target, interval, ear
4. Guided 8/15/25-minute sessions and explainable adaptation
5. Native rhythm engine and timing profile
6. Progress, Practice Intelligence, and data migration
7. TestFlight cohort and real-player validation
8. Optional CloudKit and teacher handover
9. Repertoire practice and MusicXML
10. Apple Watch companion after the main product is stable

Each roadmap item becomes its own bounded OpenSpec change.

## Release and deprecation policy

The Tauri runtime remains buildable and unchanged while the native slice is
unproven. It may be retired only after:

- the native core journeys have passed device and real-player evidence
- existing user data has a tested migration or export path
- at least one TestFlight cohort has used the native app for four weeks
- no critical audio lifecycle or data-loss issue remains open

## Verification sequencing

Human-facing tests are intentionally consolidated at the end of the integrated
vertical slice. Unit, synthetic-signal, simulator, build, and non-musician
engineering-device checks continue continuously.

The late user-test batch starts only after:

- permission, route, interruption, background, and restart recovery is implemented
- analysis is wired into the Long Tone journey
- note presentation, attempt comparison, and persistence are present
- automated native verification is green
- a signed internal or TestFlight candidate is frozen

The consolidated session covers real Bb, F, and double horn, a young learner or
teacher-guided proxy, and an adult returner. This sequencing reduces repeated
setup while preserving early technical safety checks.
