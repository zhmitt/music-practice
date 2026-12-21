# Proposal: Swift Native Audio Foundation

## Why

ToneTrainer's core product promise depends on reliable low-latency listening, clear
confidence states, and an interface that works naturally on a music stand. The
existing Tauri/Svelte/Rust implementation proved substantial product behavior and
engineering concepts, but its remaining risk sits at the WebView/native audio
boundary. ToneTrainer will therefore pivot to an Apple-first native application
instead of continuing feature development on the Tauri runtime.

This is a controlled rebuild, not a line-by-line port. Existing product specs,
instrument profiles, signal-processing tests, learner journeys, and verified
behavior remain migration evidence. Tauri-specific UI, IPC, lifecycle, and
persistence mechanisms do not become native requirements by default.

## What changes

- establish a native SwiftUI workspace targeting iPhone, iPad, and macOS
- separate practice-domain, audio-capture, signal-analysis, persistence, and UI
  responsibilities behind testable Swift modules
- prove microphone capture, signal level, pitch, confidence, stability, and audio
  lifecycle behavior with AVAudioEngine before rebuilding the wider application
- implement one diagnostic Long Tone vertical slice from permission through a
  saved attempt summary
- preserve the existing Tauri application as a read-only behavioral reference
  during migration
- replace opaque accuracy scores with confidence-aware, descriptive observations
- require synthetic-signal, recorded-horn, real-device, and real-player evidence
  before the native audio foundation is treated as complete

## Product decisions

- Apple-first means iPhone and iPad are primary practice devices; macOS is a
  first-class companion using the same domain and analysis core.
- The app remains local-first and usable without an account.
- Raw audio is ephemeral by default. Persisted history stores derived observations
  unless the learner explicitly chooses to retain or export a recording.
- The first supported instrument family remains horn, beginning with Bb horn, F
  horn, and double horn.
- Teacher workflows, cloud sync, repertoire libraries, and Apple Watch are later
  changes and do not block the native foundation.

## Supersedes

The following Tauri changes remain reference material. Their original records
stay in place and do not define the new runtime:

- `2026-03-31-app-shell-foundation`
- `2026-03-31-audio-pitch-engine`
- `2026-04-04-student-practice-journeys`
- `2026-04-06-bb-horn-practice-pedagogy`

## Impact

- new native source will live under `native/`
- the existing `frontend/` and `mockup/` directories remain available for
  comparison but receive no new feature work under this change
- release, persistence, permissions, navigation, and audio evidence become
  Apple-platform concerns
- later Swift changes can build Tone Lab, Rhythm, adaptive planning, progress,
  teacher handover, and sync on the proven native foundation
