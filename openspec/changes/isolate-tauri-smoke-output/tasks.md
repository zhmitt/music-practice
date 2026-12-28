# Isolate Tauri smoke outputs

Strand: {"name": "Isolate Tauri smoke outputs", "kind": "change", "state": "running", "headline": "The isolated native build and failure paths passed locally.", "headline_at": "2026-12-28T09:17:39Z", "chat_id": "codex://threads/01a29312-a524-7ab2-a098-7cebaf6565c3", "chat_name": "Projektabgleich und Template", "branch": "codex/isolate-tauri-smoke-output"}

## Outcome

The native Tauri smoke check exercises the current build without replacing the regular Cargo or Svelte outputs and releases the temporary executable and frontend after verification.

## Acceptance

- [x] The actual smoke command produces a Tauri debug executable and frontend in isolated output.
- [x] Success, build failure, missing promised output and interruption release the smoke directory and preserve the regular build files.
- [ ] The existing GitHub jobs, including the native smoke and quality gate, pass on the PR candidate.

## Verification

The separate checkout is based on `origin/main@898b9c3`. Recovery comes from the source and lockfiles. The temporary lane reuses the known npm and Cargo caches and the smoke copy links to the lane's installed dependencies. Available capacity before setup was about 69 GiB. Allow up to 15 GiB of additional space for the first isolated native compilation, package cache growth, the frontend, and working margin. Release the lane after verification and integration.

- With Node 22.22.3, Tauri CLI 2.10.1 and Rust 1.93.0 on macOS, the regular frontend built normally and the real Smoke Test built the frontend and executable in its own directory. A real Svelte compile error returned through Tauri's before-build hook with exit 1. The source edit was restored. All 171 pre-existing files in regular build locations and the caller's Cargo target were identical through both checks. The measured successful peak was 2,180,141,825 logical bytes in the owned directory and 0 B remained afterward.
- The CI quality-gate fixtures passed for success, SvelteKit sync failure, partial Cargo failure, missing executable and missing frontend output. A separate interrupted-build fixture returned 143 and cleaned the test output. The SQLite capability and CLI CRUD check passed. The native Smoke Test builds the app; WebView CRUD and physical device checks are separate.
- The current registry audit matched all three existing production triage entries. The old review date failed the unchanged gate. The source exposure review and Kit 3.1.1 peer metadata support the updated triage record. The unchanged parity check and quality gate passed with that record.

## Next

- Verify the PR candidate in GitHub CI before merge.
