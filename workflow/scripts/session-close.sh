#!/usr/bin/env bash
# Optional read-only handoff view, not a second lifecycle or a state writer.
set -euo pipefail
scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --change|--format) [[ -n "${2:-}" ]] || exit 2; args+=("$1" "$2"); shift 2 ;;
    --json|--all|--quiet) args+=("$1"); shift ;;
    --summary) [[ -n "${2:-}" ]] || exit 2; echo 'Summary is not persisted; edit the owning tasks.md if its actual next action changed.' >&2; shift 2 ;;
    *) echo "Unknown argument: $1; edit tasks.md, then use phase-status.sh --change <id>." >&2; exit 2 ;;
  esac
done
exec "$scripts_dir/phase-status.sh" "${args[@]}"
