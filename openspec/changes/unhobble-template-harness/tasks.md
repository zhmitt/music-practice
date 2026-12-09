# Reviewed shared harness adoption

## Outcome
Integrate the full app.dev-template harness family (`88d8334c` and `355c129`) on this repository's actual canonical baseline, preserving its product and effect controls.

## Acceptance
- [x] Record helpers are read-only and explicit indexed commit intent selects checkpoint/completion once.
- [x] Existing adapters and relevant CI callers use the same compact workflow; task-sized Gemini limits remain subject to native platform boundaries.
- [x] Actual remote product rules, source-safety precommit checks and permissions remain intact; foreign Primary/index/product work is excluded.

## Scope / non-goals
Shared contract, conditional procedures, existing adapter compatibility paths, record runtime, intent-only hook routing and their connected fixtures. No product implementation, deployment, provider/IAM change, global installation or Primary rebind. The existing OpenSpec CI workflow is reconciled; product CI is preserved.

## Tasks
- [x] Fetch the real origin and use isolated publication lane `/Users/mschmitt/.codex/worktrees/harness-publish-personal-20261209/music-practice` at baseline `5554701663b581d80f7e571f1f71cb0b843909a4`.
- [x] Reconcile the complete runtime/adapter family instead of publishing unrelated local product history.
- [x] Run focused connected positive/negative checks and preserve the original shared index.

## Verification
- Test: `bash workflow/tests/test-lean-delivery-workflow.sh` exit 0 (25 runtime/record cases).
- Test: `bash workflow/tests/test-checkpoint-commit-gate.sh` exit 0 (10 checkpoint cases).
- Test: `bash workflow/tests/test-commit-routing-efficiency.sh` exit 0 (actual disposable Git hooks, ordinary/explicit intent and negative ownership routes).
- Test: JSON/TOML parsing and scoped `git diff --check` exit 0.
- Test: the Python resolver extracted from the actual OpenSpec CI workflow passed seven positive/negative native Git fixture cases (ordinary incomplete save, completion, reopening, ambiguity, symlink rejection and archive mapping).
- Check: Primary staged entries remain byte-for-byte identical to the original ownership snapshot (index cache metadata refreshed). Foreign dirty/staged work is untouched; actual canonical product source and safety branches are preserved.
- Check: remote Actions source and native repository webhook reads show no deployment trigger for this publication path. Normal existing product checks may still run; none is replaced or bypassed.
- Evidence: local focused results `/tmp/personal-harness-integration/checks/results.json`; actual PR/remote refs and CI outcomes are recorded by GitHub and the compact publication receipt. Earlier local checks are reused only for unchanged dependencies. No product/runtime acceptance or speedup claim.

## Blocker
None for the verified local harness candidate. Native GitHub checks and branch policy govern integration.

## Next
Integrate through the normal authorized Git/PR path, preserving its native checks. Product and deployment work remain outside this change.

## Publication continuation · 9 December 2026

The full candidate was normally published as `e4af28160993305b7254105ed36d2084363ed268` in PR #6. Initial OpenSpec `spec-drift` failed because the PR body lacked the existing `OpenSpec-Change` declaration; the body is now corrected. The real source-ownership caller additionally depended on a stale task registry. This narrow successor replaces only that duplicate state dependency with a nonempty regular nonsymlink owning record, preserving declared ownership, matching source/record diff and archive transition guards. Actual routing/caller checks passed including positive operation without a registry and missing diff/empty/symlink negative cases; root source review accepted the three-path correction. Existing quality self-test fixtures now exercise the owning-record contract.

Original unrelated product CI remains preserved: `Quality Gate Negative Tests` in run 48361302470 failed with `Dependency triage review date has expired`; Frontend Checks also failed. Rust Checks, Workflow Schema and Native Build Smoke passed. Security triage dates, dependency inventory and product code were not changed. The actual branch protection requires these existing product checks, so Main integration remains blocked unless they are normally qualified. No override/merge bypass is authorized or used.
