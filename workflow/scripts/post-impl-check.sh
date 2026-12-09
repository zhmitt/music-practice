#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"
change=""
staged=false
quiet=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --change) [[ -n "${2:-}" ]] || { echo 'Missing --change value' >&2; exit 2; }; change="$2"; shift 2 ;;
    --staged) staged=true; shift ;;
    --quiet) quiet=true; shift ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done
args=()
[[ -z "$change" ]] || args+=(--change "$change")
[[ "$quiet" == false ]] || args+=(--quiet)
if [[ "$staged" == false ]]; then
  exec workflow/scripts/phase-status.sh --check-complete "${args[@]}"
fi
# Assess only staged source and affected records, never all changes/history.
git diff --cached --check
while IFS= read -r -d '' path; do
  if [[ "$path" =~ ^openspec/changes/([A-Za-z0-9][A-Za-z0-9._-]*)/tasks\.md$ ]] && [[ "${BASH_REMATCH[1]}" != archive ]]; then
    id="${BASH_REMATCH[1]}"
    [[ -z "$change" || "$id" == "$change" ]] || { echo 'Staged record differs from --change' >&2; exit 1; }
    [[ "$(git ls-files --stage -- "$path" | awk '{print $1}')" != 120000 ]] || { echo 'Staged record must not be a symlink' >&2; exit 1; }
    git show ":$path" | workflow/scripts/phase-status.sh --change "$id" --record-stdin --check-record --quiet
  fi
done < <(git diff --cached --name-only --diff-filter=ACMR -z)
[[ "$quiet" == true ]] || echo 'Staged source/record preflight passed; no completion or runtime claim.'
