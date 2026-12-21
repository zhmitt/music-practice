#!/usr/bin/env bash
# Compatibility alias for the shared read-only view.
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/post-impl-prepare.sh" "$@"
