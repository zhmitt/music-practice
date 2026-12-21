# Adopt the shared delivery workflow
Strand: {"name":"Adopt template 171cf14","kind":"change","state":"waiting","headline":"Local checks passed. Verify the exact pull request head on GitHub.","headline_at":"2026-12-21T06:19:11Z","chat_id":"codex://threads/01a29312-a524-7ab2-a098-7cebaf6565c3","chat_name":"app.dev.template - ReDev","waiting_on":"GitHub Actions for the adoption PR"}

## Outcome
Resume work from one compact record and detect incomplete handoffs without duplicating status files or replacing product checks.

## Acceptance
- [x] Planning adapters, the status parser, hooks and CI support the four-section record.
- [x] Product safeguards and project-specific checks remain intact.
- [ ] GitHub CI passes on the implementation commit.

## Scope
Adopt app.dev-template@171cf1433bd5a760f3c811fdf49f6bcdf19b8c40 via PR 7 in a separate codex/adopt-template-171cf14 worktree from e274b01c55076d2e4685c85dcbb0d4bd24c61a1b. Leave existing local work with its owners. No release or deployment.

## Verification
Confirmed the integration base and active .git-hooks. Main owns publication through the PR and checks GitHub Actions for its exact head every 30 seconds for up to 25 minutes. Merge only on success. Inspect any failure or timeout before proceeding. Remove only the merged, clean worktree and branch.

- Test: workflow/scripts/verify.sh --frontend exit 0
- The frontend verification passed 161 tests, type, lint, formatting, Tauri contract, build and route checks. Workflow validation, negative quality gates, the read-only Make targets and the dependency triage comparison also passed. Native Rust and SQLite verification runs on GitHub. The separate archive guard remains in place.
- All five workflow suites in openspec-gate.yml passed including explicit checkpoint, completion and adapter tests.
- Verified YAML, TOML, procedure links and template comparison. The actual pre-commit hook refused a frozen legacy write. Product sources and hook files are unchanged.
- Independent review found no blocking workflow regression.

## Blocker / open gates
GitHub Actions for this checkpoint on codex/adopt-template-171cf14.

## Next
Main verifies the exact PR head, records the CI result and rechecks the final head before merging.
