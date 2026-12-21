# Migration Inventory: Tauri to Native Swift

## Decision labels

- **Port behavior** — preserve semantics and fixtures; reimplement in Swift.
- **Reference** — use as comparison evidence, not production code.
- **Redesign** — preserve the user need but replace the interaction or model.
- **Defer** — move to a later bounded Swift change.
- **Drop** — do not carry into the native product.

## Signal and audio

| Existing source | Native target | Decision | Required proof |
|---|---|---|---|
| `audio/capture.rs` | `AudioEngine` | Reference | route, interruption, restart, and callback-safety tests |
| `audio/pitch.rs` | `SignalAnalysis` | Port behavior | shared synthetic and recorded-horn fixture comparison |
| `audio/level.rs` | `SignalAnalysis` | Port behavior | RMS, peak, and clipping fixture parity |
| `audio/onset.rs` | `SignalAnalysis` | Reference | onset timing measurement; native algorithm may change |
| `audio/stability.rs` | `SignalAnalysis` | Port behavior | defined window and known cent-series tests |
| `audio/instrument.rs` | `InstrumentProfiles` | Redesign | separate physical instrument, notation, display, and range |
| `audio/drone.rs` | later Tone Lab change | Defer | native playback lifecycle and tuning evidence |
| Tauri command DTOs | none | Drop | native module contracts replace IPC |
| runtime audio debug state | native diagnostics | Port behavior | every confidence/lifecycle state visible in the PoC |

## Practice domain

| Existing source | Native target | Decision |
|---|---|---|
| `music/noteUtils.ts` and tests | `PracticeDomain` | Port behavior and fixtures |
| `music/practiceProfiles.ts` and tests | `InstrumentProfiles` | Port behavior after horn-model redesign |
| `exercises/longTones.ts` | `PracticeEngine` | Port pedagogical intent; redesign attempt semantics |
| `exercises/scales.ts` | later guided-session change | Defer |
| `exercises/sessionPlan.ts` | later adaptive-session change | Reference |
| `exercises/smartSuggestion.ts` and tests | later Practice Intelligence change | Reference; recommendations must become explainable |
| session and Tone Lab stores | `PracticeEngine` state machines | Redesign |
| rhythm patterns and onset detector | later native rhythm change | Defer |
| ear/interval/target stores | later Tone Lab change | Defer |

## Learner experience

| Existing behavior | Decision |
|---|---|
| Setup/Ready/Running/Review state model | Port behavior |
| permission/signal/tentative/accepted distinction | Port and extend |
| supportive, descriptive feedback | Port as product contract |
| note name/notation/hybrid preference | Port behavior |
| concert/notated display | Port after domain redesign |
| dashboard with one primary daily action | Defer to guided-session change |
| Tone Lab modes | Defer to Tone Lab change |
| Rhythm modes | Defer to native rhythm change |
| teacher route in learner shell | Drop |
| fixed WebView sidebar/bottom-bar breakpoint | Drop; use SwiftUI size classes |
| opaque aggregate accuracy percentages | Drop from primary feedback |

## Persistence and data transition

| Existing data | Native decision |
|---|---|
| `kv` settings | map documented keys to typed native settings; unknown keys ignored and reported |
| `sessions` JSON records | define a versioned import DTO before production migration |
| raw audio | no existing migration; native raw audio remains ephemeral by default |
| imports/assignments/sharing | defer until their product changes |
| progress export | retain as a future interoperability path |

The first change uses a repository abstraction and may begin in memory. A SwiftData
schema is introduced only with explicit migration and restart evidence.

## Terminology and localization

- Reuse the existing German and English musical vocabulary as a review corpus.
- Replace web translation helpers with String Catalogs.
- Keep `start`, `continue`, `repeat`, `skip`, `finish`, and `stop` semantically
  distinct.
- Review note naming separately from UI language.
- Do not port technical detector labels directly into learner-facing text.

## Fixtures to create

1. synthetic sine tones across the horn range
2. harmonic-rich deterministic signals
3. silence, low signal, clipping, noise, and frequency glides
4. stable and intentionally unstable cent sequences
5. recorded attacks and sustained notes from Bb, F, and double horn
6. route/interruption event scripts
7. representative legacy session JSON for future import

## Deliberately retained legacy runtime

`frontend/` remains buildable reference material during this change. No new feature
is implemented there. Removal requires a separate change after native replacement,
data transition, and TestFlight evidence.
