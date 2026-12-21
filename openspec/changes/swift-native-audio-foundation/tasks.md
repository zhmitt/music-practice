# Swift native audio foundation
Strand: {"name":"Swift native audio foundation","kind":"change","state":"running","headline":"Integrate the local product on the current upstream workflow and verify the PR.","headline_at":"2026-12-21T07:54:56Z","chat_id":"codex://threads/01a29312-a524-7ab2-a098-7cebaf6565c3","chat_name":"app.dev.template - ReDev","branch":"codex/swift-native-audio-foundation"}

## Outcome
Integrate the Apple Long Tone diagnostic, audio processing and local attempt history while keeping the existing Tauri app buildable. The reference app stays available during device validation.

## Acceptance
- [x] A common Swift package supports instrument profiles, signal analysis, persistence and the Long Tone flow.
- [x] Simulator and macOS targets build without signing. The existing frontend checks pass.
- [x] A stopped or cancelled permission request cannot start capture from a late response.
- [ ] Verify permissions, route changes, interruptions, backgrounding and rapid restart on real Apple devices.
- [ ] Check latency, octave accuracy, confidence and stability with real Bb, F and double horn input.
- [ ] Run the consolidated learner journey with an approved internal candidate, an adult returner and a young learner or teacher-guided proxy.

## Verification
- Native tree ba2a685514f0a35ae55f9909f3ba1b17bd500686 on base 5f88aa9. Independent review identified a stale permission response. Regression tests cover late grants, denial and cancellation with a synthetic authorizer.
- Test: workflow/scripts/verify.sh --frontend exit 0
- Test: workflow/scripts/quality-gates-self-test.sh exit 0
- Test: workflow/scripts/native-verify.sh exit 0
- 48 Swift tests in 11 suites passed with Xcode 26.6. Both unsigned targets built successfully.
- 161 frontend tests passed. The source guard now covers native/ and has positive and negative fixtures. No Tauri sources changed.
- CI checks both runtimes. The integration owner follows the GitHub Actions checks on the PR head at 30-second intervals for up to 20 minutes, resolves any failed check and verifies the merged tree. On timeout resume from the PR head.
- Device logs, signing details, local engineering archives and recordings are excluded. Earlier local latency measurements vary by build and do not establish device acceptance.

## Blocker
Physical input and supervised practice are still needed to evaluate the product. This integration does not authorize distribution or retirement of Tauri.

## Next
The native app owner should verify device lifecycle and capture-to-analysis latency on the integrated candidate before the consolidated horn and learner tests. Keep the change active until these gates have evidence.
