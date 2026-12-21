#!/usr/bin/env bash
# Real Git hooks in a disposable repository; never touch the caller's index.
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture_root="$(mktemp -d)"
trap 'rm -rf "$fixture_root"' EXIT
fixture="$fixture_root/repo"
mkdir -p "$fixture/.git-hooks" "$fixture/workflow/scripts" "$fixture/openspec/changes/fixture" "$fixture/src"
cp "$repo_root/.git-hooks/commit-msg" "$fixture/.git-hooks/"
# Target pre-commit product/safety policy is preserved and verified separately.
# This fixture exercises only the actual commit-message routing entrypoint.
cp "$repo_root/workflow/scripts/phase-status.sh" "$fixture/workflow/scripts/"
chmod +x "$fixture/.git-hooks/"*
git -C "$fixture" init -q
git -C "$fixture" config user.name fixture
git -C "$fixture" config user.email fixture@example.invalid
printf '# Fixture\n\n## Acceptance\n- [ ] Candidate works.\n\n## Next\nImplement.\n' > "$fixture/openspec/changes/fixture/tasks.md"
printf 'export const n = 1;\n' > "$fixture/src/example.ts"
for gate in change-done checkpoint-commit-check post-impl-check spec-drift-check tasks-sync agent-evidence-check; do
  cat > "$fixture/workflow/scripts/$gate.sh" <<GATE
#!/usr/bin/env bash
printf '%s %s\\n' '$gate' "\$*" >> calls
[[ ! -f reject-$gate ]]
GATE
done
git -C "$fixture" add .git-hooks workflow/scripts openspec/changes/fixture/tasks.md src/example.ts
git -C "$fixture" commit -qm baseline
git -C "$fixture" config core.hooksPath .git-hooks
cd "$fixture"
fail() { echo "FAIL: $*" >&2; exit 1; }
reject() { if git commit -qm "$1" > "$fixture_root/rejection.log" 2>&1; then fail "accepted $1"; fi; }
calls() {
  local actual=''
  [[ ! -f calls ]] || actual="$(cat calls)"
  [[ "$actual" == "$1" ]] || fail "expected gates [$1], got [$actual]"
  : > calls
}
change() { printf 'export const n = %s;\n' "$1" > src/example.ts; git add src/example.ts; }

touch reject-post-impl-check reject-spec-drift-check reject-tasks-sync reject-agent-evidence-check
change 2
git commit -qm 'fix: tiny coherent change needs no scaffold'
calls ''
change 3
printf '// ordinary local reminder\n' >> src/example.ts
git add src/example.ts
reject $'fix: duplicate owner\n\nChange-Id: fixture\nChange-Id: fixture'
reject $'fix: missing record\n\nChange-Id: absent'
reject $'fix: conflicting intent\n\nChange-Id: fixture\nWorkflow-Checkpoint: other'
git commit -qm $'fix: ordinary linked change\n\nChange-Id: fixture'
calls ''

change 4
touch reject-checkpoint-commit-check
reject $'save: incomplete work\n\nWorkflow-Checkpoint: fixture'
calls 'checkpoint-commit-check --change fixture --message-file .git/COMMIT_EDITMSG --quiet'
rm reject-checkpoint-commit-check
git commit -qm $'save: incomplete work\n\nWorkflow-Checkpoint: fixture'
calls 'checkpoint-commit-check --change fixture --message-file .git/COMMIT_EDITMSG --quiet'

change 5
touch reject-change-done
reject $'finish: explicit intent\n\nWorkflow-Complete: fixture'
calls 'change-done --change fixture --record-stdin --quiet'
rm reject-change-done
git commit -qm $'finish: explicit intent\n\nWorkflow-Complete: fixture'
calls 'change-done --change fixture --record-stdin --quiet'

# Worktree assertions cannot override the staged candidate.
change 6
printf '# Fixture\n\n## Acceptance criteria ##\n  * [X] Candidate works.\n' > openspec/changes/fixture/tasks.md
git commit -qm $'fix: only code staged\n\nChange-Id: fixture'
calls ''
git add openspec/changes/fixture/tasks.md
printf '# Fixture\n\n## Acceptance\n- [ ] Worktree newer.\n' > openspec/changes/fixture/tasks.md
touch reject-change-done
git commit -qm $'save: checked acceptance is progress, not completion\n\nChange-Id: fixture'
calls ''
change 61
reject $'finish: explicit staged acceptance\n\nWorkflow-Complete: fixture'
calls 'change-done --change fixture --record-stdin --quiet'
rm reject-change-done
git commit -qm $'finish: explicit staged acceptance\n\nWorkflow-Complete: fixture'
calls 'change-done --change fixture --record-stdin --quiet'

# Stage the reopened record so source-safety cases do not assert completion.
git add openspec/changes/fixture/tasks.md
git commit -qm 'save: reopen acceptance'
calls ''
mkdir -p openspec/changes/other
printf '# Other\n\n## Acceptance\n- [ ] Pending\n' > openspec/changes/other/tasks.md
change 7
printf '\nRelated record: other.\n' >> openspec/changes/fixture/tasks.md
git add openspec/changes/fixture/tasks.md openspec/changes/other/tasks.md
reject 'fix: multiple records without an explicit owner'
calls ''
reject $'fix: conflicting related owner\n\nChange-Id: other\nWorkflow-Checkpoint: fixture'
calls ''
git commit -qm $'fix: one owner with supporting record\n\nChange-Id: fixture'
calls ''

# Supporting records may contain completed historical acceptance. They never
# request another lifecycle check, including after metadata or evidence edits.
printf '# Other\n\n## Acceptance\n- [x] Historical result.\n' > openspec/changes/other/tasks.md
git add openspec/changes/other/tasks.md
touch reject-change-done reject-checkpoint-commit-check
git commit -qm 'docs: historical acceptance is not completion intent'
calls ''
printf 'Project: {"id":"scntsts/fixture"}\n' > "$fixture_root/project"
cat "$fixture_root/project" openspec/changes/other/tasks.md > "$fixture_root/moved"
cp "$fixture_root/moved" openspec/changes/other/tasks.md
change 8
git add openspec/changes/other/tasks.md
reject $'fix: named owner absent from related record edits\n\nChange-Id: fixture'
calls ''
printf '\nProject reference moved.\n' >> openspec/changes/fixture/tasks.md
git add openspec/changes/fixture/tasks.md
git commit -qm $'fix: atomic project move and implementation\n\nChange-Id: fixture'
calls ''
printf '\n## Verification\nProject: historical evidence\n' >> openspec/changes/other/tasks.md
printf '\nSupporting reference changed.\n' >> openspec/changes/fixture/tasks.md
change 9
git add openspec/changes/fixture/tasks.md openspec/changes/other/tasks.md
git commit -qm $'save: supporting evidence does not request completion\n\nChange-Id: fixture'
calls ''
# Explicit checkpoint/Done still route to the named owner, never the supporting
# complete record, and their failures still refuse the actual Git commit.
change 10
reject $'save: explicit checkpoint still refuses\n\nWorkflow-Checkpoint: fixture'
calls 'checkpoint-commit-check --change fixture --message-file .git/COMMIT_EDITMSG --quiet'
reject $'finish: explicit completion still refuses\n\nWorkflow-Complete: fixture'
calls 'change-done --change fixture --record-stdin --quiet'
rm reject-change-done reject-checkpoint-commit-check
# A supporting indexed regular-to-symlink type change cannot hide from ACMRT.
saved_other="$(cat openspec/changes/other/tasks.md)"
printf '\nRelated index safety.\n' >> openspec/changes/fixture/tasks.md
git add openspec/changes/fixture/tasks.md
rm openspec/changes/other/tasks.md
ln -s "$fixture_root/foreign-record.md" openspec/changes/other/tasks.md
printf '# Foreign\n' > "$fixture_root/foreign-record.md"
git add openspec/changes/other/tasks.md
reject $'fix: unsafe related record\n\nChange-Id: fixture'
calls ''
rm openspec/changes/other/tasks.md
printf '%s\n' "$saved_other" > openspec/changes/other/tasks.md
git add openspec/changes/other/tasks.md
git commit -qm $'fix: supporting records stay index-safe\n\nChange-Id: fixture'
calls ''
# Connect the exact real read-only parser, beyond the routing doubles above.
cp "$repo_root/workflow/scripts/change-done.sh" "$repo_root/workflow/scripts/phase-status.sh" workflow/scripts/
chmod +x workflow/scripts/change-done.sh workflow/scripts/phase-status.sh
cat > openspec/changes/fixture/tasks.md <<'RECORD'
# Fixture
Status: complete
## Outcome
Demonstrate a consistent completed record.
## Acceptance criteria ##
  * [X] The fixture outcome is recorded.
## Scope
Fixture files only.
## Tasks
- [x] Record the fixture outcome.
## Verification
- Test: fixture assertion exit 0
## Next
None
RECORD
git add openspec/changes/fixture/tasks.md
printf '# Newer incomplete worktree\n' > openspec/changes/fixture/tasks.md
git commit -qm $'finish: indexed record passes real validator\n\nWorkflow-Complete: fixture'
calls ''
git add openspec/changes/fixture/tasks.md
reject $'finish: invalid indexed record refuses real validator\n\nWorkflow-Complete: fixture'
calls ''
# A waiting strand cannot close, even if a newer worktree shows it as done.
cp "$repo_root/workflow/scripts/checkpoint-commit-check.sh" workflow/scripts/
cat > openspec/changes/fixture/tasks.md <<'RECORD'
Strand: {"name":"Fixture","kind":"bugfix","state":"waiting","waiting_on":"CI","headline":"Check CI.","headline_at":"2026-12-11T00:00:00Z","chat_id":"codex://threads/00000000-0000-4000-8000-000000000000","chat_name":"Fixture"}
## Outcome
Show the correct selection.
## Acceptance
- [x] Selection updated.
## Verification
- [x] Die Ansicht zeigt die Auswahl.
## Next
-
RECORD
git add openspec/changes/fixture/tasks.md
sed 's/"waiting","waiting_on":"CI"/"done"/' openspec/changes/fixture/tasks.md > "$fixture_root/done.md"
cp "$fixture_root/done.md" openspec/changes/fixture/tasks.md
reject $'finish: waiting strand\n\nWorkflow-Complete: fixture'
grep -Fq 'open Strand state: waiting' "$fixture_root/rejection.log"
git show :openspec/changes/fixture/tasks.md | sed '$d' > openspec/changes/fixture/tasks.md
printf 'Inspect CI run 123.\n## Blocker / open gates\nCI run 123\n' >> openspec/changes/fixture/tasks.md
git add openspec/changes/fixture/tasks.md
git commit -qm $'save: actual waiting checkpoint\n\nWorkflow-Checkpoint: fixture'
cp "$fixture_root/done.md" openspec/changes/fixture/tasks.md
git add openspec/changes/fixture/tasks.md
git commit -qm $'finish: compact strand\n\nWorkflow-Complete: fixture'
rm openspec/changes/fixture/tasks.md
ln -s "$fixture_root/foreign-record.md" openspec/changes/fixture/tasks.md
printf '# Foreign record\n' > "$fixture_root/foreign-record.md"
git add openspec/changes/fixture/tasks.md
reject $'finish: symlink record refuses before completion\n\nWorkflow-Complete: fixture'
grep -Fq 'regular indexed change record' "$fixture_root/rejection.log"
calls ''
# The actual source-ownership caller accepts one owning record without a registry.
guard="$repo_root/workflow/scripts/openspec-implementation-guard.sh"
rm openspec/changes/fixture/tasks.md
printf '# One actual owning record\n' > openspec/changes/fixture/tasks.md
own_diff=$'M\tworkflow/scripts/example.sh\nM\topenspec/changes/fixture/tasks.md\n'
printf '%s' "$own_diff" | OPENSPEC_GUARD_ROOT="$fixture" "$guard" --change fixture >/dev/null
if printf 'M\tworkflow/scripts/example.sh\n' | OPENSPEC_GUARD_ROOT="$fixture" "$guard" --change fixture >/dev/null 2>&1; then fail 'accepted source without its owning record diff'; fi
: > openspec/changes/fixture/tasks.md
if printf '%s' "$own_diff" | OPENSPEC_GUARD_ROOT="$fixture" "$guard" --change fixture >/dev/null 2>&1; then fail 'accepted empty owning record'; fi
rm openspec/changes/fixture/tasks.md
ln -s "$fixture_root/foreign-record.md" openspec/changes/fixture/tasks.md
if printf '%s' "$own_diff" | OPENSPEC_GUARD_ROOT="$fixture" "$guard" --change fixture >/dev/null 2>&1; then fail 'accepted symlink owning record'; fi
echo 'PASS: ordinary zero validators, one staged completion/checkpoint route, ownership and indexed safety refusals'
