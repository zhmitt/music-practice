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
The original PR checks failed expired dependency triage. The reviewed repair now passes local frontend/audit/negative checks; independent review and normal nine-context PR CI remain pending.

## Next
Publish the bounded dependency repair to existing PR #6; one owner follows normal CI to terminal, then merge only after all nine required checks and independent review pass. No deployment.

## Publication continuation · 9 December 2026

The full candidate was normally published as `e4af28160993305b7254105ed36d2084363ed268` in PR #6. Initial OpenSpec `spec-drift` failed because the PR body lacked the existing `OpenSpec-Change` declaration; the body is now corrected. The real source-ownership caller additionally depended on a stale task registry. This narrow successor replaces only that duplicate state dependency with a nonempty regular nonsymlink owning record, preserving declared ownership, matching source/record diff and archive transition guards. Actual routing/caller checks passed including positive operation without a registry and missing diff/empty/symlink negative cases; root source review accepted the three-path correction. Existing quality self-test fixtures now exercise the owning-record contract.

Original unrelated product CI remains preserved: `Quality Gate Negative Tests` in run 48361302470 failed with `Dependency triage review date has expired`; Frontend Checks also failed. Rust Checks, Workflow Schema and Native Build Smoke passed. Security triage dates, dependency inventory and product code were not changed. The actual branch protection requires these existing product checks, so Main integration remains blocked unless they are normally qualified. No override/merge bypass is authorized or used.


## Authorized blocker repair · 9 December 2026

The user's instruction to resolve the Music blocker and bring this repository
cleanly onto Main authorizes this dependency repair and normal Git/PR/CI path.
The original failed runs remain in GitHub; no check, hook or branch requirement
is suppressed. The isolated lane and original Primary/index ownership above
remain unchanged. Fresh native repository reads found no webhooks/deployments
and only GitHub Actions checks; the tracked workflows run CI/OpenSpec only.

Actual current review found ten affected entries in the original omit-dev
lockfile, beyond the seven July entries. Compatible dependency remediation
updates Kit 2.70.4, Svelte 5.60.2, Vite 7.3.8, static adapter 3.0.11 and affected
transitives. Developer-tool fixes remove the full audit's critical/moderate
findings too. Native npm 10.9.8 update/audit-fix repeatedly hit an Arborist
`edgesOut` error; explicit version updates and temporary pinned npm 11.6.4
completed the compatible lock repair without force, global installation or
repository/CI toolchain changes. Ordinary `npm ci` then succeeded.

The actual final omit-dev audit contains three entries (one high/two low),
full audit four (one high/three low, including unused adapter-auto). The remaining
Kit/cookie advisories have concretely absent prerequisites in this static/IPC
application; `docs/dependency-audit.md` documents each advisory, source/config
binding, mitigation and finite 23 December review. Kit 3's required Vite 8,
TypeScript 6 and adapter/plugin migration is not silently introduced for absent
surfaces. This is not a zero-vulnerability or native runtime acceptance claim.

Verification on the repaired lock/config:
- Test: ordinary `npm ci` exit 0; `workflow/scripts/verify.sh --frontend` exit 0:
  typecheck, lint, formatting, Tauri contracts, static build, five HTTP-200 routes,
  17 test files and 158 tests passed.
- Test: `python3 workflow/scripts/dependency-audit-check.py /tmp/music-audit-after-20261209.json`
  exit 0, exact three-package inventory. Raw omit-dev and full audits report
  vulnerabilities (exit 1), not network errors or fabricated zero findings.
- Test: `bash workflow/scripts/quality-gates-self-test.sh` exit 0, including the
  same-package new-advisory negative. Its fixture now selects an actually present
  package instead of Vite, which the remediation removed from the inventory;
  the rejection assertion and actual audit checker are unchanged.
- Check: `git diff --check` exit 0. Existing unchanged Rust/native checks are
  reused locally and will run normally in PR CI for the new dependency candidate.
- Evidence: `/tmp/music-audit-{after,all}-20261209.json` and focused
  `/tmp/music-{verify-frontend,quality-negative}-20261209.log`; GitHub retains
  original PR failures and the forthcoming exact-candidate CI results.

Independent source/security review and exact-candidate PR CI remain pending;
no deployment or completion is inferred from these local results.
