#!/usr/bin/env bash
# Preserve one incomplete indexed record; this is never a completion gate.
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"
change=""
message=""
staged_only=false
quiet=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --change) [[ -n "${2:-}" ]] || { echo 'Missing --change value' >&2; exit 2; }; change="$2"; shift 2 ;;
    --message-file) [[ -n "${2:-}" ]] || { echo 'Missing --message-file value' >&2; exit 2; }; message="$2"; shift 2 ;;
    --staged-only) staged_only=true; shift ;;
    --quiet) quiet=true; shift ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done
[[ "$change" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ && "$change" != archive ]] || { echo 'One valid --change is required' >&2; exit 2; }
if [[ "$staged_only" == false ]]; then
  [[ -r "$message" ]] || { echo 'A readable --message-file is required' >&2; exit 2; }
  count="$(grep -Ec '^Workflow-Checkpoint:' "$message" || true)"
  [[ "$count" == 1 ]] && grep -Fxq "Workflow-Checkpoint: $change" "$message" || { echo 'Exactly one matching Workflow-Checkpoint trailer is required' >&2; exit 1; }
fi
record="openspec/changes/$change/tasks.md"
git diff --cached --name-only --diff-filter=ACMR | grep -Fxq "$record" || { echo 'Stage the one owning tasks.md preservation record' >&2; exit 1; }
[[ "$(git ls-files --stage -- "$record" | awk '{print $1}')" != 120000 ]] || { echo 'A checkpoint record must not be a symlink' >&2; exit 1; }
args=(--change "$change" --record-stdin --check-preservation)
[[ "$quiet" == false ]] || args+=(--quiet)
git show ":$record" | workflow/scripts/phase-status.sh "${args[@]}"
[[ "$quiet" == true ]] || echo "Checkpoint preserves $change; no Done or runtime acceptance is claimed."
