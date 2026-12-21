#!/usr/bin/env bash
# Current adapter contract; no old/new administrative-engine parity obligation.
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
python3 - "$repo_root" <<'PY'
import json
import subprocess
import sys
import tempfile
import textwrap
from pathlib import Path

root = Path(sys.argv[1])
# Exercise the starter record and the actual tool instructions selected by CI.
adapters = ('.codex/prompts-src/opsx-propose.md', '.codex/skills/openspec-propose/SKILL.md',
            '.claude/commands/opsx/propose.md', '.gemini/commands/opsx/propose.toml',
            '.gemini/skills/openspec-propose/SKILL.md')
bodies = []
for name in adapters:
    source = (root / name).read_text()
    bodies.append((source.split('"""')[1] if name.endswith('.toml') else source.split('---', 2)[2]).strip())
assert len(set(bodies)) == 1, 'Planning adapters have drifted'
# Derived apps own their README. Exercise a minimal shared record directly.
example = """Strand: {"name":"Fixture","kind":"bugfix","state":"running","headline":"Check the selection.","headline_at":"2026-12-11T00:00:00Z","chat_id":"codex://threads/00000000-0000-4000-8000-000000000000","chat_name":"Fixture"}
## Outcome
Show the selected option.
## Acceptance
- [ ] Changing the selection updates the label.
## Verification
- [ ] Check the component.
## Next
Exercise the component.
"""
view = subprocess.run(['bash', str(root / 'workflow/scripts/phase-status.sh'), '--change', 'example',
                       '--record-stdin', '--check-record', '--json'],
                      input=example, capture_output=True, text=True, check=True)
data = json.loads(view.stdout)
assert data['state'] == 'running' and not data['complete'] and data['acceptance_total'] > 0
print('PASS: planning adapters agree and a compact strand starts open')

# Execute the workflow's exact intent resolver locally, without a CI/provider call.
workflow = (root / '.github/workflows/openspec-gate.yml').read_text()
assert 'github.event.pull_request.body' not in workflow
for label in ('spec-drift', 'pr-claim-evidence', 'tasks-consistency'):
    assert f'  {label}:\n' in workflow and f'    name: {label}\n' in workflow
block = workflow.split("python3 - <<'PY'\n", 1)[1].split("\n          PY", 1)[0]
resolver = textwrap.dedent(block)
with tempfile.TemporaryDirectory() as directory:
    target = Path(directory)
    def git(*args):
        return subprocess.check_output(['git', *args], cwd=target, text=True).strip()
    git('init', '-q')
    git('config', 'user.name', 'fixture')
    git('config', 'user.email', 'fixture@example.invalid')
    scripts = target / 'workflow/scripts'
    scripts.mkdir(parents=True)
    (scripts / 'phase-status.sh').write_bytes((root / 'workflow/scripts/phase-status.sh').read_bytes())
    record = target / 'openspec/changes/fixture/tasks.md'
    record.parent.mkdir(parents=True)
    record.write_text('# Goal\n\n## Acceptance\n- [ ] Works.\n')
    git('add', 'openspec/changes/fixture/tasks.md')
    git('commit', '-qm', 'baseline')
    base = git('rev-parse', 'HEAD')
    output = target / 'intent-output'
    def resolve():
        import os
        result = subprocess.run(['python3', '-c', resolver], cwd=target,
                                env={**os.environ, 'BASE_SHA': base, 'GITHUB_OUTPUT': str(output)},
                                capture_output=True, text=True, check=True, timeout=5)
        value = output.read_text()
        output.unlink()
        return value
    record.write_text(record.read_text() + '\nStill implementing.\n')
    git('add', 'openspec/changes/fixture/tasks.md')
    git('commit', '-qm', 'save incomplete work')
    assert resolve() == 'contracts=false\ncompleted=\n'
    record.write_text('# Goal\n\n## Acceptance criteria ##\n  * [X] Works.\n')
    # A newer complete worktree cannot promote an incomplete HEAD record.
    assert resolve() == 'contracts=false\ncompleted=\n'
    git('add', 'openspec/changes/fixture/tasks.md')
    git('commit', '-qm', 'accept actual candidate')
    assert resolve() == 'contracts=false\ncompleted=\n'
    record.write_text('# Goal\n\n## Acceptance\n- [ ] Reopened.\n')
    # Checked candidate boxes and newer worktree text are not explicit intent.
    assert resolve() == 'contracts=false\ncompleted=\n'
    git('add', 'openspec/changes/fixture/tasks.md')
    git('commit', '-qm', 'reopen work')
    # A prior implicit checked record alone is not a completion claim at new HEAD.
    assert resolve() == 'contracts=false\ncompleted=\n'
    # Isolate each one-file PR so an earlier match cannot hide a missing trigger.
    base = git('rev-parse', 'HEAD')
    for path in (
        'AGENTS.md', 'CLAUDE.md', 'GEMINI.md', 'README.md', 'docs/architecture.md',
        'openspec/config.yaml', 'openspec/specs/workflow-governance/spec.md',
        'workflow/procedures/verification.md', 'workflow/templates/compact-core.md',
        '.codex/prompts-src/opsx-apply.md', '.codex/skills/openspec-apply/SKILL.md',
        '.claude/agents/implementer.md', '.claude/commands/opsx/apply.md',
        '.gemini/agents/opsx-reviewer.md', '.gemini/commands/opsx/apply.toml',
        '.gemini/skills/openspec-apply/SKILL.md', 'scripts/install-codex-prompts.sh',
    ):
        source = target / path
        source.parent.mkdir(parents=True, exist_ok=True)
        source.write_text('fixture\n')
        git('add', path)
        git('commit', '-qm', 'update ' + path)
        assert resolve() == 'contracts=true\ncompleted=\n', path
        base = git('rev-parse', 'HEAD')
    git('mv', 'AGENTS.md', 'docs/old.md')
    git('commit', '-qm', 'move instructions out of the contract')
    assert resolve() == 'contracts=true\ncompleted=\n'
    base = git('rev-parse', 'HEAD')
    (target / 'docs/old.md').write_text('history\n')
    git('commit', '-qm', 'edit unrelated markdown', 'docs/old.md')
    assert resolve() == 'contracts=false\ncompleted=\n'
    marker = target / '.github/workflows/example.yml'
    marker.parent.mkdir(parents=True)
    marker.write_text('name: fixture\n')
    git('add', '.github/workflows/example.yml')
    git('commit', '-qm', 'explicit finish\n\nWorkflow-Complete: fixture')
    assert resolve() == 'contracts=true\ncompleted=openspec/changes/fixture/tasks.md\n'
    # A later explicit preservation supersedes completion in this same PR.
    marker.write_text('name: preserved fixture\n')
    git('add', '.github/workflows/example.yml')
    git('commit', '-qm', 'preserve reopened work\n\nWorkflow-Checkpoint: fixture')
    assert resolve() == 'contracts=true\ncompleted=\n'
    marker.write_text('name: accepted fixture\n')
    git('add', '.github/workflows/example.yml')
    git('commit', '-qm', 'explicit final finish\n\nWorkflow-Complete: fixture')
    assert resolve() == 'contracts=true\ncompleted=openspec/changes/fixture/tasks.md\n'
    # Explicit completion survives archival in the same PR through candidate bytes.
    record.write_text('''Status: complete
## Outcome
The fixture works.
## Acceptance criteria ##
  * [X] Works.
## Scope
Fixture only.
## Tasks
- [x] Perform the fixture check.
## Verification
- Test: fixture assertion exit 0
## Next
None
''')
    archived = target / 'openspec/changes/archive/fixture/tasks.md'
    archived.parent.mkdir(parents=True)
    git('mv', 'openspec/changes/fixture/tasks.md', 'openspec/changes/archive/fixture/tasks.md')
    git('add', 'openspec/changes/archive/fixture/tasks.md')
    git('commit', '-qm', 'archive accepted record')
    assert resolve() == 'contracts=true\ncompleted=openspec/changes/archive/fixture/tasks.md\n'
    value = git('show', 'HEAD:openspec/changes/archive/fixture/tasks.md')
    subprocess.run(['bash', str(root / 'workflow/scripts/change-done.sh'), '--change', 'fixture',
                    '--record-stdin', '--quiet'], input=value, text=True, check=True)
    # Both locations are ambiguous rather than silently preferring one.
    record.write_text(archived.read_text())
    git('add', 'openspec/changes/fixture/tasks.md')
    git('commit', '-qm', 'ambiguous duplicate record')
    try:
        resolve()
        raise AssertionError('Ambiguous candidate record accepted')
    except subprocess.CalledProcessError as error:
        assert 'unambiguous candidate record' in error.stderr
    git('rm', 'openspec/changes/fixture/tasks.md')
    archived.unlink()
    archived.symlink_to(target / 'outside-record.md')
    git('add', 'openspec/changes/archive/fixture/tasks.md')
    git('commit', '-qm', 'symlink candidate record')
    try:
        resolve()
        raise AssertionError('Symlink candidate record accepted')
    except subprocess.CalledProcessError as error:
        assert 'regular candidate record' in error.stderr
print('PASS: CI resolver ignores incomplete work, detects actual completion and relevant workflow contracts')

PY
