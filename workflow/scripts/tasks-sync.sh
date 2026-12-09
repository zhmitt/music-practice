#!/usr/bin/env bash
# Optional derived view only; the owning tasks.md files are never synchronized.
set -euo pipefail
scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
args=()
selected=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --change) [[ -n "${2:-}" ]] || { echo 'Missing --change value' >&2; exit 2; }; args+=(--change "$2"); selected=true; shift 2 ;;
    --dry-run|--check) shift ;;
    --json) args+=(--format json); shift ;;
    --format) [[ -n "${2:-}" ]] || exit 2; args+=(--format "$2"); shift 2 ;;
    --quiet) args+=(--quiet); shift ;;
    *) echo "Unknown argument: $1; optional views are stdout only." >&2; exit 2 ;;
  esac
done
[[ "$selected" == true ]] || args+=(--all)
exec "$scripts_dir/phase-status.sh" "${args[@]}"
