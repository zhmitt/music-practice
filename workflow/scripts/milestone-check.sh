#!/usr/bin/env bash
# Retired helper: a read-only redirect to the sole current record parser.
set -euo pipefail
scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --change|--format) [[ -n "${2:-}" ]] || exit 2; args+=("$1" "$2"); shift 2 ;;
    --json|--all|--quiet) args+=("$1"); shift ;;
    *) echo "$(basename "$0") no longer scaffolds, synchronizes or validates a separate milestone lifecycle. Edit openspec/changes/<id>/tasks.md and use workflow/scripts/phase-status.sh --change <id> (or change-done.sh for completion)." >&2; exit 2 ;;
  esac
done
exec "$scripts_dir/phase-status.sh" "${args[@]}"
