#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
repo="$fixture/project"
scratch="$fixture/test scratch"
foreign_target="$fixture/existing cargo target"
mkdir -p "$fixture/bin" "$scratch" "$foreign_target" "$repo/workflow/scripts" \
  "$repo/frontend/src/routes" "$repo/frontend/src-tauri/capabilities"
cp "$root/workflow/scripts/"{native-build-sqlite-smoke,sqlite-capability-check}.sh "$repo/workflow/scripts/"
cp "$root/frontend/src-tauri/capabilities/default.json" "$repo/frontend/src-tauri/capabilities/"
cat > "$repo/frontend/.gitignore" <<'IGNORE'
/build/
/.svelte-kit/
/node_modules/
/src-tauri/target/
/src-tauri/gen/
/.env*
IGNORE
printf '%s\n' 'tracked frontend input' > "$repo/frontend/src/routes/+page.svelte"
touch "$repo/frontend/src/removed.ts"
git -C "$repo" init -q
git -C "$repo" add -- frontend
rm "$repo/frontend/src/removed.ts"
printf '%s\n' 'untracked frontend input' > "$repo/frontend/src/local-change.ts"
printf '%s\n' 'private fixture' > "$repo/frontend/.env.local"
outputs=(build .svelte-kit node_modules src-tauri/target src-tauri/gen)
for output in "${outputs[@]}"; do
  mkdir -p "$repo/frontend/$output"
  printf '%s\n' "$output" > "$repo/frontend/$output/retained"
done
printf '%s\n' 'caller cargo output' > "$foreign_target/retained"

mkdir "$repo/frontend/node_modules/.bin"
cat > "$repo/frontend/node_modules/.bin/svelte-kit" <<'KIT'
#!/usr/bin/env bash
set -euo pipefail
[[ "$#" == 1 && "$1" == sync && ! -e .svelte-kit ]]
mkdir .svelte-kit
touch .svelte-kit/tsconfig.json
if [[ "$SMOKE_CASE" == failed-sync ]]; then
  echo "Injected SvelteKit sync failure" >&2
  exit 31
fi
KIT
chmod +x "$repo/frontend/node_modules/.bin/svelte-kit"

cat > "$fixture/bin/cargo" <<'CARGO'
#!/usr/bin/env bash
set -euo pipefail
[[ "$#" == 4 && "$*" == "tauri build --debug --no-bundle" ]]
frontend=$(pwd -P)
test_root=$(dirname "$frontend")
[[ "$frontend" == "$FIXTURE_SCRATCH"/tonetrainer-tauri-smoke.*/frontend ]]
[[ "$CARGO_TARGET_DIR" == "$test_root/cargo" ]]
[[ "$(readlink node_modules)" == "$FIXTURE_PROJECT/frontend/node_modules" ]]
[[ $(cat src/routes/+page.svelte) == "tracked frontend input" ]]
[[ $(cat src/local-change.ts) == "untracked frontend input" ]]
[[ -f .svelte-kit/tsconfig.json ]]
for input in build .svelte-kit/retained src-tauri/target src-tauri/gen .env.local src/removed.ts; do
  [[ ! -e "$input" ]]
done

mkdir -p build .svelte-kit src-tauri/gen "$CARGO_TARGET_DIR/debug"
touch .svelte-kit/fixture src-tauri/gen/fixture
if [[ "$SMOKE_CASE" != missing-frontend ]]; then
  touch build/index.html
fi
if [[ "$SMOKE_CASE" != missing-binary ]]; then
  touch "$CARGO_TARGET_DIR/debug/tonetrainer"
  chmod +x "$CARGO_TARGET_DIR/debug/tonetrainer"
fi
if [[ "$SMOKE_CASE" == failed-build ]]; then
  echo "Injected failure after writing partial output" >&2
  exit 23
fi
CARGO
chmod +x "$fixture/bin/cargo"

run_case() {
  local scenario="$1" expected="$2" message="$3" status output
  if PATH="$fixture/bin:$PATH" TMPDIR="$scratch" CARGO_TARGET_DIR="$foreign_target" \
    FIXTURE_PROJECT="$repo" FIXTURE_SCRATCH="$(cd "$scratch" && pwd -P)" SMOKE_CASE="$scenario" \
    bash "$repo/workflow/scripts/native-build-sqlite-smoke.sh" > "$fixture/run.log" 2>&1; then
    status=0
  else
    status=$?
  fi
  if [[ "$status" -ne "$expected" ]] || ! grep -Fq "$message" "$fixture/run.log"; then
    cat "$fixture/run.log" >&2
    printf '%s exited %s, expected %s\n' "$scenario" "$status" "$expected" >&2
    exit 1
  fi
  [[ -z "$(ls -A "$scratch")" ]]
  [[ $(cat "$foreign_target/retained") == "caller cargo output" ]]
  for output in "${outputs[@]}"; do
    [[ $(cat "$repo/frontend/$output/retained") == "$output" ]]
  done
}

run_case success 0 'Native Tauri debug executable and frontend build verified'
run_case failed-sync 31 'Injected SvelteKit sync failure'
run_case failed-build 23 'Injected failure after writing partial output'
run_case missing-binary 1 'Expected native debug application was not produced'
run_case missing-frontend 1 'Expected frontend build was not produced'
echo "Tauri smoke output isolation checks passed."
