# Tool adapters and starter adoption

Goal: every tool and actual working lane follows the same delivery contract.

Codex skills, Claude commands/hooks, Gemini commands/skills/agents and optional
prompt sources reference AGENTS.md and the owning tasks.md. They must not invent
another lifecycle or mandatory artifact. No automatic prepare/sync/check on each
edit, compulsory role telemetry, opt-in legacy validator or parallel process.

The existing entrypoints are selected individually, never run as a ritual chain:

- phase-status.sh --change <id>: read the selected record; --all is an explicit overview.
- change-done.sh --change <id>: optional read-only record consistency check; explicit completion commits invoke it.
- checkpoint-commit-check.sh: validate a staged owning record for an explicit incomplete handoff.
- tasks-sync.sh / session-close.sh: optional derived display, not state synchronization.

Retired preparation/milestone entrypoints may point to this same path; they must
not retain the previous multi-file lifecycle. Historical state stays readable.

For downstream adoption verify each actual cwd/HEAD, dirty/index ownership,
effective hook files (not merely hookspath), adapters and loaded instructions.
Prepare one coherent cutover from a reviewed exact upstream commit, replacing old
entrypoints. Preserve app-specific acceptance/effect gates and unrelated dirty
work. Coordinate active owners so product work and in-flight operations continue
safely; a governance update never reauthorizes a consumed lease/retry/deployment.
No global rebase, process freeze or runtime restart is implied.

For a new application customize product/configuration and actual checks with
existing tooling. Keep this template product-agnostic and update shared rules
here first. Optional global prompts are generated from versioned repo sources;
never silently install global hooks/prompts as part of repository adoption.

## Compare a reviewed template locally

In a derived application's existing openspec/config.yaml keep one top-level
comment `# Upstream template: app.dev-template@<commit>`. Replace the placeholder
with the full 40-character lowercase Git SHA actually adopted. The template's
own placeholder is intentionally unset. Confirm the baseline from history first
if a project has no reliable reference. Never infer it from today's main.

```sh
python3 workflow/scripts/template-diff.py --template /path/to/app.dev-template \
  --commit <reviewed-full-sha> --target /path/to/derived-app
```

Run the helper from the trusted template checkout. Both commits must already
exist locally. Review ancestry and authority separately. The comparison reads
the target working files, including uncommitted changes. It compares bytes and
executable bits for shared paths in either template revision. Product-only
paths, product documentation and config contents beyond the marker are excluded.

The first two columns show additions, modifications and deletions relative to
the baseline. Review upstream changes, preserve local deviations and reconcile
overlaps explicitly. Already-applied means the target matches the reviewed file.
Exit 0 means the comparison ran, even with differences. Discard partial output
on error. The helper neither fetches nor applies changes. Update the marker only
after an authorized adoption, including resolution of local differences and tests.

Before removing retired paths in a derived app, check actual local consumers.
The template retired claim-evidence-check.sh and spec-drift-check.sh. The CI job
names remain. Use actual caller tests and the existing explicit record checks.
Milestone and preparation aliases still provide read-only views. The compact-core
template now links to AGENTS.md. Import the reviewed rules from AGENTS.md itself.
