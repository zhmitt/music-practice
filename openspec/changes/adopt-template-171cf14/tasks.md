# Adopt the shared delivery workflow
Strand: {"name":"Adopt template 171cf14","kind":"change","state":"done","headline":"The shared workflow and project checks passed locally and in GitHub Actions.","headline_at":"2026-12-21T06:23:50Z","chat_id":"codex://threads/01a29312-a524-7ab2-a098-7cebaf6565c3","chat_name":"app.dev.template - ReDev"}

## Outcome
Resume work from one compact record and detect incomplete handoffs without duplicating status files or replacing product checks.

## Acceptance
- [x] Planning adapters, the status parser, hooks and CI support the four-section record.
- [x] Product safeguards and project-specific checks remain intact.
- [x] GitHub CI passes on the implementation commit.

## Scope
Adopt app.dev-template@171cf1433bd5a760f3c811fdf49f6bcdf19b8c40 via PR 7 in a separate codex/adopt-template-171cf14 worktree from e274b01c55076d2e4685c85dcbb0d4bd24c61a1b. Leave existing local work with its owners. No release or deployment.

## Verification
Confirmed the integration base and active .git-hooks.

- Test: workflow/scripts/verify.sh --frontend exit 0
- The frontend verification passed 161 tests, type, lint, formatting, Tauri contract, build and route checks. Workflow validation, negative quality gates, the read-only Make targets and the dependency triage comparison also passed. Native Rust and SQLite verification runs on GitHub. The separate archive guard remains in place.
- All five workflow suites in openspec-gate.yml passed including explicit checkpoint, completion and adapter tests.
- Verified YAML, TOML, procedure links and template comparison. The actual pre-commit hook refused a frozen legacy write. Product sources and hook files are unchanged.
- Independent review found no blocking workflow regression.
- GitHub Actions passed for d5dd5a679e2f01f950dcc5361c9c8e37fa38b86a in the [adoption PR](https://github.com/zhmitt/music-practice/pull/9). Runs [50742079149](https://github.com/zhmitt/music-practice/actions/runs/50742079149), [50742079206](https://github.com/zhmitt/music-practice/actions/runs/50742079206).
- Publication requires successful checks on the final PR head. The PR retains the merge result.

## Next
None.
