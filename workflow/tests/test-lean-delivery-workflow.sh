#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
exec python3 - "$repo_root" <<'PY'
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

SOURCE = Path(sys.argv.pop())
SCRIPTS = ('phase-status', 'change-done', 'post-impl-check', 'checkpoint-commit-check', 'tasks-sync', 'session-close', 'post-impl-prepare', 'milestone-sync', 'milestone-check')
RECORD = '''# One current change
## Outcome
A bounded fixture outcome.
## Acceptance
- [x] The agreed behavior is accepted.
## Scope / decisions
Only the synthetic fixture; no external effects.
## Tasks
- [x] Implement the bounded behavior.
## Verification
- Test: focused fixture command exit 0
## Next
None.
'''

class CurrentRuntime(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / 'workflow/scripts').mkdir(parents=True)
        for name in SCRIPTS:
            shutil.copy2(SOURCE / f'workflow/scripts/{name}.sh', self.root / f'workflow/scripts/{name}.sh')
        self.record = self.root / 'openspec/changes/one/tasks.md'
        self.record.parent.mkdir(parents=True)
        self.record.write_text(RECORD)

    def run_script(self, name='change-done', *args, ok=True, stdin=None):
        r = subprocess.run([str(self.root / f'workflow/scripts/{name}.sh'), *args], cwd=self.root, input=stdin, capture_output=True, text=True)
        self.assertEqual(r.returncode == 0, ok, r.stdout + r.stderr)
        return r

    def test_one_record_completes_without_any_legacy_files(self):
        r = self.run_script('change-done', '--change', 'one')
        self.assertIn('not executed or independently attested', r.stdout)
        self.assertEqual(sorted(p.name for p in self.record.parent.iterdir()), ['tasks.md'])
        self.assertFalse((self.root / 'workflow/state').exists())
        data = json.loads(self.run_script('phase-status', '--change', 'one', '--format', 'json').stdout)
        self.assertTrue(data['complete'])
        self.assertEqual(data['tasks_total'], 1)
        self.assertEqual(data['acceptance_total'], 1)

    def test_incomplete_acceptance_and_pending_ci_annotation_are_not_done(self):
        for replacement in ('- [ ] The agreed behavior is accepted.', '- [ ] The agreed behavior is accepted. (pending CI run)', '- [~] The agreed behavior is accepted.'):
            with self.subTest(replacement=replacement):
                self.record.write_text(RECORD.replace('- [x] The agreed behavior is accepted.', replacement))
                self.run_script('change-done', '--change', 'one', ok=False)
        self.record.write_text(RECORD.replace('- [x] Implement', '- [ ] Implement'))
        self.run_script('change-done', '--change', 'one', ok=False)

    def test_declared_failed_missing_or_unexecuted_results_never_pass(self):
        for evidence in ('', '- Test: focused fixture command exit 1', '- Check: CI exit 1.', '- Test: focused fixture command not run', '- Check: browser acceptance failed', '- Check: pending CI run', '- Check: CI blocked', '- Check: CI failed: run 123', '- Check: CI pending: run 123', '- Check: CI: pending run 123', '- Check: failure: browser unavailable', 'Not yet verified.', '- Test: focused fixture command exit 0\nCI pending', '- Test: focused fixture command exit 0\nResult: blocked'):
            with self.subTest(evidence=evidence):
                self.record.write_text(RECORD.replace('- Test: focused fixture command exit 0', evidence))
                self.run_script('change-done', '--change', 'one', ok=False)

    def test_resolved_same_check_keeps_failure_history_readable(self):
        self.record.write_text(RECORD.replace('- Test: focused fixture command exit 0', '- Test: focused fixture command exit 1\n- Test: focused fixture command exit 0'))
        self.run_script('change-done', '--change', 'one')

    def test_waiting_blocked_or_active_intent_blocks_done(self):
        for state in ('external_wait', 'user_action_pending', 'parked', 'blocked', 'waiting', 'active_write', 'open', 'ready_for_verify'):
            with self.subTest(state=state):
                self.record.write_text(f'Orchestration: {state}\n' + RECORD)
                self.run_script('change-done', '--change', 'one', ok=False)
        self.record.write_text('Status: done\nOrchestration: external_wait\n' + RECORD)
        self.run_script('change-done', '--change', 'one', ok=False)

    def test_actual_next_or_blocker_remains_incomplete(self):
        self.record.write_text(RECORD.replace('None.', 'Deploy the candidate and verify its smoke.'))
        self.run_script('change-done', '--change', 'one', ok=False)
        self.record.write_text('Blocker: CI has not finished.\n' + RECORD)
        self.run_script('change-done', '--change', 'one', ok=False)

    def test_shape_requires_only_the_current_record_contract(self):
        for section in ('Outcome', 'Scope / decisions', 'Verification', 'Next'):
            with self.subTest(section=section):
                self.record.write_text(RECORD.replace('## ' + section, '## Unrelated'))
                self.run_script('change-done', '--change', 'one', ok=False)
        self.record.write_text(RECORD.replace('- [x] The agreed behavior is accepted.', '\n'.join('- [x] Criterion ' + str(n) for n in range(4))))
        self.run_script('change-done', '--change', 'one')
        self.record.write_text(RECORD.replace('- [x] The agreed behavior is accepted.', ''))
        self.run_script('change-done', '--change', 'one', ok=False)

    def test_real_noncommand_results_need_no_synthetic_exit_code(self):
        for evidence in ('Browser: reopened the saved draft; the displayed total matched the invoice.',
                         '- Check: independent source review accepted the scoped correction.',
                         '- Check: browser flow passed; actual receipt in existing CI artifact.',
                         '- Check: negative authorization passed; unauthorized access was blocked.',
                         '- Check: failure recovery passed.',
                         'Failure recovery passed.',
                         'Results checked:\n  failed/pending states were rejected; valid browser results accepted.'):
            with self.subTest(evidence=evidence):
                self.record.write_text(RECORD.replace('- Test: focused fixture command exit 0', evidence))
                self.run_script('change-done', '--change', 'one')

    def test_consistent_prose_is_never_attested_as_sufficient_evidence(self):
        self.record.write_text(RECORD.replace('- Test: focused fixture command exit 0',
                                             'https://example.invalid/claimed-result'))
        result = self.run_script('change-done', '--change', 'one')
        self.assertIn('not executed or independently attested', result.stdout)

    def test_fenced_or_commented_success_cannot_manufacture_evidence(self):
        for hidden in ('```\n- Test: invented exit 0\n```', '<!--\n- Test: invented exit 0\n-->'):
            with self.subTest(hidden=hidden):
                self.record.write_text(RECORD.replace('- Test: focused fixture command exit 0', hidden))
                self.run_script('change-done', '--change', 'one', ok=False)
        self.record.write_text(RECORD + '\n<!-- unclosed')
        self.run_script('change-done', '--change', 'one', ok=False)

    def test_auto_selection_is_unambiguous_and_ids_cannot_escape(self):
        self.run_script('change-done')
        second = self.root / 'openspec/changes/two/tasks.md'
        second.parent.mkdir()
        second.write_text(RECORD)
        self.run_script('phase-status', ok=False)
        self.run_script('change-done', ok=False)
        self.run_script('phase-status', '--change', 'one')
        self.run_script('phase-status', '--change', '../one', ok=False)
        self.run_script('phase-status', '--change', 'one', '--change', 'two', ok=False)
        self.run_script('phase-status', '--record-stdin', ok=False, stdin=RECORD)
        self.assertEqual(len(json.loads(self.run_script('phase-status', '--all', '--json').stdout)), 2)

    def test_stdin_checks_the_supplied_record_not_newer_worktree(self):
        self.run_script('change-done', '--change', 'one', '--record-stdin', stdin=RECORD.replace('- [x] Implement', '- [ ] Implement'), ok=False)
        self.record.write_text('newer invalid worktree bytes')
        self.run_script('change-done', '--change', 'one', '--record-stdin', stdin=RECORD)

    def test_read_only_checks_and_retired_helpers_never_scaffold(self):
        def snapshot():
            return {str(p.relative_to(self.root)): hashlib.sha256(p.read_bytes()).hexdigest() for p in self.root.rglob('*') if p.is_file()}
        before = snapshot()
        for script, args in [('phase-status', ['--change', 'one']), ('change-done', ['--change', 'one']), ('post-impl-check', ['--change', 'one']), ('tasks-sync', []), ('tasks-sync', ['--check']), ('session-close', ['--change', 'one', '--summary', 'An ephemeral handoff']), ('post-impl-prepare', ['--change', 'one']), ('milestone-sync', ['--change', 'one']), ('milestone-check', ['--change', 'one'])]:
            self.run_script(script, *args)
        for script in ('post-impl-prepare', 'milestone-sync', 'milestone-check'):
            self.run_script(script, '--change', 'one', '--touch', ok=False)
        self.assertEqual(snapshot(), before)

class ProjectView(unittest.TestCase):
    setUp = CurrentRuntime.setUp
    run_script = CurrentRuntime.run_script

    # Reuse the synthetic runtime only; no source-repository record is executed.
    def project(self, **overrides):
        data = dict(id='scntsts/app.north-sea-ultra', context='scntsts', state='waiting',
                    lane=str(self.root.resolve()), updatedAt='2026-10-27T06:00:00Z')
        data.update(overrides)
        return data

    def write_project(self, data=None, body=RECORD, path=None):
        path = path or self.record
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text('Project: ' + json.dumps(data if data is not None else self.project()) + '\n' + body)

    def view(self, ok=True, *args):
        return json.loads(self.run_script('phase-status', '--project', '--format', 'json', *args, ok=ok).stdout)

    def header(self, state='done', **overrides):
        strand = dict(name='Fixture', kind='bugfix', state=state,
                      headline='Check the bounded fixture.', headline_at='2026-12-11T00:00:00Z',
                      chat_id='codex://threads/00000000-0000-4000-8000-000000000000',
                      chat_name='Fixture - Main')
        if state == 'waiting':
            strand['waiting_on'] = 'Existing fixture result'
        if state == 'needs_martin':
            strand['needs_martin'] = dict(type='decision', question='Which fixture should be used?',
                                          since=strand['headline_at'])
        strand.update(overrides)
        return 'Strand: ' + json.dumps(strand) + '\n'

    def test_strand_and_project_are_independent(self):
        project = self.project(state='active')
        for state in ('running', 'waiting', 'needs_martin', 'done'):
            with self.subTest(state=state):
                self.write_project(project, self.header(state) + RECORD)
                self.assertEqual(self.view()['project'], project)
                result = self.run_script('change-done', '--change', 'one', '--json', ok=state == 'done')
                data = json.loads(result.stdout)
                self.assertEqual(data['state'], state)
                self.assertEqual(data['complete'], state == 'done')
        self.record.write_text(self.header() + RECORD)
        self.assertEqual(self.view()['status'], 'undeclared')
        self.assertEqual([p.name for p in self.record.parent.iterdir()], ['tasks.md'])

    def test_compact_strand_and_unfinished_optional_tasks(self):
        compact = RECORD.split('## Scope')[0] + '## Verification' + RECORD.split('## Verification')[1]
        self.record.write_text(self.header() + compact.replace('None.', 'Nichts mehr zu tun.'))
        data = json.loads(self.run_script('change-done', '--json').stdout)
        self.assertEqual(data['tasks_total'], 0)
        self.assertTrue(data['complete'])
        for bad in (compact.replace('[x]', '[ ]'), compact + '## Tasks\n- [ ] Fix\n',
                    compact + '## Blocker / open gates\nCI', compact.replace('None.', 'Noch prüfen.')):
            self.record.write_text(self.header() + bad)
            data = json.loads(self.run_script('change-done', '--json', ok=False).stdout)
            self.assertNotEqual(data['state'], 'done')
            self.assertTrue(data['record_errors'])

    def test_invalid_or_misplaced_strand_never_falls_back_to_legacy(self):
        for header in ('Strand: {bad}\n', self.header('unknown'), self.header() * 2,
                       self.header().replace('{', '{"state":"waiting",', 1),
                       self.header('waiting', waiting_on=''), self.header('needs_martin', needs_martin={}),
                       self.header(waiting_on='old'), self.header() + 'Status: waiting\n',
                       self.header().replace('{', '{"extra": NaN,', 1),
                       self.header(chat_id='codex://threads/----' + '0' * 32), self.header(headline_at='2026-02-31T12:00:00Z'),
                       '## Notes\n' + self.header()):
            with self.subTest(header=header):
                self.record.write_text(header + RECORD)
                self.run_script('change-done', ok=False)

    def test_strand_checkpoint_replaces_legacy_status(self):
        for state, old in [('waiting', 'Status: done'), ('running', 'Orchestration: external_wait')]:
            data = self.header(state) + RECORD.replace('None.', 'Recheck CI.') + '## Blocker\nCI\n'
            self.record.write_text(data)
            self.run_script('phase-status', '--check-preservation')
            self.record.write_text(old + '\n' + data)
            self.run_script('phase-status', '--check-preservation', ok=False)

    def test_verification_results_and_localized_prose(self):
        for evidence, ok in [('CI steht noch aus.', False), ('- Check: CI steht noch aus.', False),
                             ('- Check: CI pending', False), ('- [ ] Review', False),
                             ('- [x] Anzeige korrigiert.', True), ('Browserprüfung erfolgreich.', True),
                             ('- Check: app test exit 1', False), ('* Check: smoke exit 1', False),
                             ('- [x] Test: smoke exit 1', False), ('* Blocker: Waiting', False),
                             ('Test: pending', False), ('Runtime: pending', False), ('Deployment: waiting', False)]:
            with self.subTest(evidence=evidence):
                self.record.write_text(self.header() + RECORD.replace('- Test: focused fixture command exit 0', evidence))
                self.run_script('change-done', ok=ok)

    def test_project_states_are_explicit_and_never_inferred_from_checkboxes(self):
        expected_keys = {'schemaVersion', 'status', 'sourceRoot', 'record', 'project',
                         'isAuthoritativeLane', 'outcome', 'blocker', 'nextStep', 'errors', 'evidenceLimit'}
        for state in ('active', 'waiting', 'paused', 'done', 'dropped'):
            with self.subTest(state=state):
                self.write_project(self.project(state=state), RECORD.replace('- [x]', '- [ ]'))
                data = self.view()
                self.assertEqual(set(data), expected_keys)
                self.assertEqual(data['status'], 'declared')
                self.assertEqual(data['project'], self.project(state=state))
                self.assertTrue(data['isAuthoritativeLane'])
                self.assertEqual(data['sourceRoot'], str(self.root.resolve()))
                self.assertEqual(data['record'], 'openspec/changes/one/tasks.md')
                self.assertEqual(data['outcome'], 'A bounded fixture outcome.')
                self.assertEqual(data['nextStep'], 'None.')
                self.assertIsNone(data['blocker'])
                self.assertEqual(data['errors'], [])
                self.assertIn('no execution, authorization, CI, release or live acceptance', data['evidenceLimit'])
                self.assertFalse(any(key in data for key in ('complete', 'release', 'verification_results')))

    def test_project_undeclared_ignores_legacy_status_and_does_not_infer_done(self):
        self.record.write_text('Status: done\n' + RECORD)
        data = self.view()
        self.assertEqual(data['status'], 'undeclared')
        for key in ('record', 'project', 'outcome', 'blocker', 'nextStep'):
            self.assertIsNone(data[key])
        self.assertFalse(data['isAuthoritativeLane'])
        self.run_script('change-done', '--change', 'one')
        for hidden in ('<!-- Project: invalid JSON', '```\nProject: invalid JSON'):
            self.record.write_text(hidden)
            self.assertEqual(self.view()['status'], 'undeclared')

    def test_project_rejects_metadata_that_cannot_be_published(self):
        bad = [dict(state='complete'), dict(state=True), dict(context='unknown'),
               dict(context='aiio'), dict(id='scntsts/../escape'), dict(id='scntsts/é'),
               dict(id='scntsts/' + 'x' * 129), dict(id='scntsts/$(touch PWNED)'),
               dict(lane='relative'), dict(lane='/tmp/../elsewhere'), dict(lane='//tmp'),
               dict(lane='/tmp/line\nbreak'), dict(lane='/tmp/null\0byte'),
               dict(lane='/' + 'x' * 4096), dict(updatedAt='now'),
               dict(updatedAt='2026-10-27T06:00:00+00:00'),
               dict(updatedAt='2026-02-30T06:00:00Z'), dict(updatedAt='2026-10-27T25:00:00Z'),
               dict(unexpected='field')]
        missing = self.project()
        del missing['state']
        for metadata in [self.project(**item) for item in bad] + [missing, [], None]:
            with self.subTest(metadata=metadata):
                if metadata is None:
                    self.record.write_text('Project: null\n' + RECORD)
                else:
                    self.write_project(metadata)
                data = self.view(False)
                self.assertEqual(data['status'], 'invalid')
                self.assertIsNone(data['project'])
                self.assertIsNone(data['outcome'])
                self.assertTrue(data['errors'])
        self.assertFalse((self.root / 'PWNED').exists())

    def test_project_contexts_dates_and_slug_bounds(self):
        for context in ('scntsts', 'aiio', 'personal', 'zhmitt'):
            with self.subTest(context=context):
                self.write_project(self.project(context=context, id=context + '/' + 'x' * 128,
                                                updatedAt='2000-02-29T00:00:00Z'))
                self.assertEqual(self.view()['status'], 'declared')

    def test_project_malformed_json_duplicate_keys_and_limits(self):
        valid = json.dumps(self.project())
        raw_values = ['{', valid[:-1] + ', "state": "done"}',
                      valid.replace('"waiting"', 'NaN'), '[1,2]',
                      '{"' + 'x' * (16 * 1024) + '":0}',
                      valid + ' trailing']
        for raw in raw_values:
            with self.subTest(raw=raw[:70]):
                self.record.write_text('Project: ' + raw + '\n' + RECORD)
                self.assertEqual(self.view(False)['status'], 'invalid')
        self.record.write_bytes(b'Project: ' + valid.encode() + b'\n' + b'x' * (1024 * 1024))
        self.assertEqual(self.view(False)['status'], 'invalid')
        self.record.write_bytes(b'Project: \xff\n')
        self.assertEqual(self.view(False)['status'], 'invalid')

    def test_project_hidden_declarations_sections_and_first_alias(self):
        hidden = 'Project: ' + json.dumps(self.project(state='done'))
        body = ('# Record\n```json\n' + hidden + '\n## Outcome\nHidden fence\n```\n'
                '<!--\n' + hidden + '\n## Outcome\nHidden comment\n-->\n'
                '## Outcome\nVisible outcome. <!-- hidden inline -->\n'
                '## Outcome\nDo not replace the first outcome.\n'
                '## Open gates\nAwait human input.\n'
                '## Blocker\nDo not replace the first blocker.\n'
                '## Next action\nResume the scoped task.\n'
                '## Next step\nDo not replace the first next step.\n')
        self.write_project(body=body)
        data = self.view()
        self.assertEqual(data['status'], 'declared')
        self.assertEqual(data['outcome'], 'Visible outcome.')
        self.assertEqual(data['blocker'], 'Await human input.')
        self.assertEqual(data['nextStep'], 'Resume the scoped task.')
        self.record.write_text('```\n' + hidden + '\n```\n<!-- ' + hidden + ' -->\n' + RECORD)
        self.assertEqual(self.view()['status'], 'undeclared')
        self.record.write_text(RECORD + '\n' + hidden + '\n')
        self.assertEqual(self.view()['status'], 'undeclared')
        self.write_project(body='# Only a heading\n')
        data = self.view()
        self.assertIsNone(data['outcome'])
        self.assertIsNone(data['blocker'])
        self.assertIsNone(data['nextStep'])

    def test_project_unrelated_legacy_body_and_large_records_do_not_block(self):
        self.write_project()
        other = self.record.parent.parent / 'legacy/tasks.md'
        other.parent.mkdir()
        for unrelated in ('# Legacy\n## Outcome\nProject: ordinary body prose.\n',
                          '# Legacy\n## Outcome\n```\nunclosed historical fence',
                          '# Legacy\n<!-- an unclosed historical comment',
                          RECORD + 'x' * (1024 * 1024)):
            with self.subTest(unrelated=unrelated[:60]):
                other.write_text(unrelated)
                self.assertEqual(self.view()['status'], 'declared')
        # Without a bounded end to the header a declaration cannot be excluded.
        other.write_text('x' * (1024 * 1024 + 1))
        self.assertEqual(self.view(False)['status'], 'invalid')

    def test_project_duplicates_fail_closed_in_one_or_multiple_records(self):
        self.write_project()
        line = 'Project: ' + json.dumps(self.project()) + '\n'
        self.record.write_text(line + self.record.read_text())
        data = self.view(False)
        self.assertEqual(data['status'], 'conflict')
        self.assertIsNone(data['project'])
        self.write_project()
        self.write_project(self.project(state='done'), path=self.record.parent.parent / 'two/tasks.md')
        data = self.view(False)
        self.assertEqual(data['status'], 'conflict')
        self.assertIsNone(data['record'])
        self.assertIsNone(data['outcome'])
        self.assertFalse(data['isAuthoritativeLane'])

    def test_project_redirect_exposes_no_stale_work_sections(self):
        # The target need not exist and is never opened or followed.
        lane = '/not-present/project-worktree'
        self.write_project(self.project(lane=lane), RECORD + '\n## Blocker\nStale blocker.\n')
        data = self.view()
        self.assertEqual(data['status'], 'redirect')
        self.assertEqual(data['project']['lane'], lane)
        self.assertFalse(data['isAuthoritativeLane'])
        for key in ('outcome', 'blocker', 'nextStep'):
            self.assertIsNone(data[key])

    def test_project_skips_archive_nested_and_symlinked_inputs(self):
        self.write_project(path=self.record.parent.parent / 'archive/old/tasks.md')
        self.write_project(path=self.record.parent / 'nested/tasks.md')
        outside = self.root / 'outside'
        self.write_project(path=outside / 'tasks.md')
        (self.record.parent.parent / 'linked-dir').symlink_to(outside, target_is_directory=True)
        self.record.unlink()
        self.record.symlink_to(outside / 'tasks.md')
        self.assertEqual(self.view()['status'], 'undeclared')
        self.record.unlink()
        self.write_project()
        self.assertEqual(self.view()['status'], 'declared')
        changes = self.record.parent.parent
        changes.rename(changes.with_name('saved-changes'))
        changes.symlink_to(changes.with_name('saved-changes'), target_is_directory=True)
        self.assertEqual(self.view()['status'], 'undeclared')

    def test_project_directory_bound_and_incompatible_flags(self):
        for i in range(4096):
            (self.record.parent.parent / ('extra-' + str(i))).mkdir()
        self.assertEqual(self.view(False)['status'], 'invalid')
        for args in [('--change', 'one'), ('--all',), ('--check-record',), ('--check-complete',),
                     ('--check-preservation',), ('--record-stdin',), ('--quiet',)]:
            with self.subTest(args=args):
                self.run_script('phase-status', '--project', *args, ok=False)

    def test_project_readonly_json_alias_physical_root_and_portable_block(self):
        self.write_project()
        before = {str(p.relative_to(self.root)): hashlib.sha256(p.read_bytes()).hexdigest()
                  for p in self.root.rglob('*') if p.is_file()}
        expected = self.view()
        alias = json.loads(self.run_script('phase-status', '--project', '--json').stdout)
        self.assertEqual(alias, expected)
        self.run_script('phase-status', '--project')
        # A legacy reader can adopt only this block and retain its own exact path.
        phase = self.root / 'workflow/scripts/phase-status.sh'
        block = phase.read_text().split('# BEGIN PROJECT STATUS VIEW', 1)[1].split('# END PROJECT STATUS VIEW', 1)[0]
        self.assertEqual({str(p.relative_to(self.root)): hashlib.sha256(p.read_bytes()).hexdigest()
                          for p in self.root.rglob('*') if p.is_file()}, before)
        phase.write_text('#!/usr/bin/env bash\nset -euo pipefail\n# BEGIN PROJECT STATUS VIEW' + block + '# END PROJECT STATUS VIEW\nprintf "%s\\n" "legacy unchanged"\n')
        self.assertEqual(self.view(), expected)
        self.assertEqual(self.run_script('phase-status').stdout, 'legacy unchanged\n')

unittest.main()
PY
