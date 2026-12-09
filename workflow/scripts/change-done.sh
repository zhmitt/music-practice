#!/usr/bin/env bash
# Read-only completion consistency; never scaffold or execute evidence.
set -euo pipefail
scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$scripts_dir/phase-status.sh" --check-complete "$@"
