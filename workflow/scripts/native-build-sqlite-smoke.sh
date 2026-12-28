#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
"$repo_root/workflow/scripts/sqlite-capability-check.sh"
if [[ ! -d "$repo_root/frontend/node_modules" ]]; then
  echo "Install frontend dependencies with npm ci in frontend/ first." >&2
  exit 1
fi

test_root=$(cd "${TMPDIR:-/tmp}" && mktemp -d "$(pwd -P)/tonetrainer-tauri-smoke.XXXXXX")
cleanup() {
  local result=$?
  if ! rm -rf -- "$test_root"; then
    printf 'Could not remove Tauri smoke output at %s\n' "$test_root" >&2
    if [[ "$result" -eq 0 ]]; then result=1; fi
  fi
  exit "$result"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Reuse installed dependencies. Keep both Tauri's before-build hook and its
# working files in the disposable copy, using the current frontend sources.
git -C "$repo_root" ls-files -z --cached --others --exclude-standard -- frontend/ |
  while IFS= read -r -d '' input; do
    if [[ -f "$repo_root/$input" || -L "$repo_root/$input" ]]; then
      printf '%s\0' "$input"
    fi
  done |
  tar -C "$repo_root" -cf - --null -T - |
  tar -C "$test_root" -xf -
ln -s "$repo_root/frontend/node_modules" "$test_root/frontend/node_modules"

export CARGO_TARGET_DIR="$test_root/cargo"
cd "$test_root/frontend"
./node_modules/.bin/svelte-kit sync
cargo tauri build --debug --no-bundle

if [[ ! -x "$CARGO_TARGET_DIR/debug/tonetrainer" ]]; then
  echo "Expected native debug application was not produced: $CARGO_TARGET_DIR/debug/tonetrainer" >&2
  exit 1
fi
if [[ ! -f build/index.html ]]; then
  echo "Expected frontend build was not produced: $test_root/frontend/build/index.html" >&2
  exit 1
fi
echo "Native Tauri debug executable and frontend build verified in disposable output."
echo "Evidence boundary: WebView SQLite CRUD is NOT executed headlessly; physical app launch remains required."
