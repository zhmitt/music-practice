#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
exec python3 - "$repo_root" <<'PY'
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

SOURCE = Path(sys.argv.pop())
INCOMPLETE = '''# Preserved work
Orchestration: external_wait
Blocker: exact CI run has not finished.
## Outcome
Deliver the bounded fixture behavior.
## Acceptance
- [ ] The runtime result is actually accepted.
## Scope
Only this synthetic fixture.
## Tasks
- [x] Implement the local slice.
- [ ] Verify the final candidate. (pending CI run)
## Verification
- Test: focused local check exit 0
- Check: exact CI run pending
## Next
Consume the recorded CI result, then run the bounded native smoke.
'''

class Preservation(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        subprocess.run(['git', 'init', '-q', str(self.root)], check=True)
        (self.root / 'workflow/scripts').mkdir(parents=True)
        for name in ('phase-status', 'change-done', 'post-impl-check', 'checkpoint-commit-check'):
            shutil.copy2(SOURCE / f'workflow/scripts/{name}.sh', self.root / f'workflow/scripts/{name}.sh')
        self.path = 'openspec/changes/fixture.checkpoint/tasks.md'
        self.file = self.root / self.path
        self.file.parent.mkdir(parents=True)
        self.file.write_text(INCOMPLETE)
        self.message = self.root / 'message'
        self.message.write_text('Preserve work\n\nWorkflow-Checkpoint: fixture.checkpoint\n')
        self.stage()

    def stage(self):
        subprocess.run(['git', 'add', '--', self.path], cwd=self.root, check=True)

    def call(self, name='checkpoint-commit-check', *args, ok=True):
        r = subprocess.run([str(self.root / f'workflow/scripts/{name}.sh'), *args], cwd=self.root, capture_output=True, text=True)
        self.assertEqual(r.returncode == 0, ok, r.stdout + r.stderr)
        return r

    def checkpoint(self, ok=True):
        return self.call('checkpoint-commit-check', '--change', 'fixture.checkpoint', '--message-file', str(self.message), ok=ok)

    def snapshot(self):
        return {str(p.relative_to(self.root)): hashlib.sha256(p.read_bytes()).hexdigest() for p in self.root.rglob('*') if p.is_file()}

    def test_single_indexed_record_preserves_without_becoming_done(self):
        before = self.snapshot()
        self.checkpoint()
        self.call('checkpoint-commit-check', '--change', 'fixture.checkpoint', '--staged-only')
        self.call('change-done', '--change', 'fixture.checkpoint', ok=False)
        self.assertEqual(self.snapshot(), before)
        self.assertFalse((self.root / 'workflow/state').exists())

    def test_combined_blocker_heading_in_index(self):
        self.file.write_text(INCOMPLETE.replace('Blocker: ', '## Blocker / open gates\n'))
        self.stage()
        self.checkpoint()

    def test_checkpoint_uses_index_not_unstaged_replacement(self):
        self.file.write_text('invalid newer worktree')
        self.checkpoint()
        self.file.write_text(INCOMPLETE.replace('Blocker: exact CI run has not finished.\n', ''))
        self.stage()
        self.file.write_text(INCOMPLETE)
        self.checkpoint(ok=False)

    def test_missing_evidence_next_or_blocker_rejects(self):
        for bad in (INCOMPLETE.replace('Blocker: exact CI run has not finished.\n', ''), INCOMPLETE.replace('Consume the recorded CI result, then run the bounded native smoke.', 'TBD'), INCOMPLETE.replace('- Test: focused local check exit 0\n- Check: exact CI run pending', '')):
            with self.subTest(record=bad):
                self.file.write_text(bad)
                self.stage()
                self.checkpoint(ok=False)

    def test_honest_failed_result_can_be_preserved(self):
        self.file.write_text(INCOMPLETE.replace('- Test: focused local check exit 0', '- Test: focused local check exit 1'))
        self.stage()
        self.checkpoint()
        self.call('change-done', '--change', 'fixture.checkpoint', ok=False)

    def test_plain_result_preserves_without_a_second_evidence_format(self):
        self.file.write_text(INCOMPLETE.replace('- Test: focused local check exit 0\n- Check: exact CI run pending',
                                               'Browser: the draft reopened with the saved total. CI pending.'))
        self.stage()
        self.checkpoint()
        self.call('change-done', '--change', 'fixture.checkpoint', ok=False)

    def test_matching_exact_trailer_is_required(self):
        for text in ('No trailer', 'Workflow-Checkpoint: wrong\n', 'Workflow-Checkpoint: fixture.checkpoint extra\n', 'Workflow-Checkpoint: fixture.checkpoint\nWorkflow-Checkpoint: fixture.checkpoint\n'):
            with self.subTest(message=text):
                self.message.write_text(text)
                self.checkpoint(ok=False)

    def test_missing_indexed_record_rejects(self):
        subprocess.run(['git', 'rm', '--cached', '--', self.path], cwd=self.root, capture_output=True, check=True)
        self.checkpoint(ok=False)

    def test_complete_record_uses_done_route_not_checkpoint(self):
        complete = INCOMPLETE.replace('Orchestration: external_wait\nBlocker: exact CI run has not finished.\n', 'Blocker: None.\n').replace('- [ ]', '- [x]').replace('- Check: exact CI run pending', '- Check: exact CI run exit 0').replace('Consume the recorded CI result, then run the bounded native smoke.', 'None.')
        self.file.write_text(complete)
        self.stage()
        self.checkpoint(ok=False)
        self.call('change-done', '--change', 'fixture.checkpoint')

    def test_staged_preflight_has_no_global_or_completion_gate(self):
        old = self.root / 'openspec/changes/archive/unrelated/tasks.md'
        old.parent.mkdir(parents=True)
        old.write_text('malformed old history')
        self.call('post-impl-check', '--staged')
        self.file.write_text(INCOMPLETE.replace('## Scope\nOnly this synthetic fixture.\n', ''))
        self.stage()
        self.call('post-impl-check', '--staged', ok=False)

    def test_staged_record_symlink_is_not_read_as_a_record(self):
        self.file.unlink()
        self.file.symlink_to(self.message)
        self.stage()
        self.checkpoint(ok=False)
        self.call('post-impl-check', '--staged', ok=False)

unittest.main()
PY
