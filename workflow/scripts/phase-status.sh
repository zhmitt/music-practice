#!/usr/bin/env bash
# Sole read-only parser: validates declarations; never executes their evidence.
set -euo pipefail
# BEGIN PROJECT STATUS VIEW
# Portable opt-in reader; this block is independent of the normal change gates.
for project_status_arg in "$@"; do
    if [[ "$project_status_arg" == --project ]]; then
        project_status_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
        exec python3 - "$project_status_root" "$@" <<'PROJECT_STATUS'
import argparse
from datetime import datetime
import json
import os
from pathlib import Path
import re
import stat
import sys

parser = argparse.ArgumentParser(description='Read declared project data only; no execution or acceptance is attested.')
parser.add_argument('--project', action='store_true', required=True)
parser.add_argument('--format', choices=('text', 'json'), default='text')
parser.add_argument('--json', action='store_true')
args = parser.parse_args(sys.argv[2:])
root = Path(sys.argv[1])
result = dict(schemaVersion=1, status='undeclared', sourceRoot=str(root), record=None,
              project=None, isAuthoritativeLane=False, outcome=None, blocker=None,
              nextStep=None, errors=[], evidenceLimit='Declared project/work-record data only; no execution, authorization, CI, release or live acceptance is attested.')
errors, declarations = [], []
MAX_RECORD, MAX_LINE, MAX_DIRS = 1024 * 1024, 16 * 1024, 4096

def pairs(items):
    value = {}
    for key, item in items:
        if key in value:
            raise ValueError('duplicate JSON key: ' + key)
        value[key] = item
    return value

def reject_constant(value):
    raise ValueError('invalid JSON constant: ' + value)

def metadata(raw):
    data = json.loads(raw, object_pairs_hook=pairs, parse_constant=reject_constant)
    keys = ('id', 'context', 'state', 'lane', 'updatedAt')
    if not isinstance(data, dict) or set(data) != set(keys) or any(not isinstance(data[k], str) for k in keys):
        raise ValueError('Project requires exactly five string fields: ' + ', '.join(keys))
    if data['context'] not in ('scntsts', 'aiio', 'personal', 'zhmitt'):
        raise ValueError('unknown project context')
    if not re.fullmatch(re.escape(data['context']) + r'/[A-Za-z0-9][A-Za-z0-9._-]{0,127}', data['id']):
        raise ValueError('project id must be <context>/<safe ASCII slug of 1-128 characters>')
    if data['state'] not in ('active', 'waiting', 'paused', 'done', 'dropped'):
        raise ValueError('unknown project state')
    lane = data['lane']
    if (not lane.startswith('/') or len(lane.encode('utf-8')) > 4096
            or any(ord(char) < 32 or ord(char) == 127 for char in lane)
            or os.path.normpath(lane) != lane or lane.startswith('//')):
        raise ValueError('lane must be a bounded canonical absolute path without control characters')
    if not re.fullmatch(r'[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z', data['updatedAt']):
        raise ValueError('updatedAt must use UTC YYYY-MM-DDTHH:MM:SSZ')
    try:
        datetime.strptime(data['updatedAt'], '%Y-%m-%dT%H:%M:%SZ')
    except ValueError:
        raise ValueError('updatedAt is not a valid UTC date/time') from None
    return {key: data[key] for key in keys}

def visible_lines(text):
    # Keep line boundaries while removing hidden comments, including inline ones.
    text = re.sub(r'<!--.*?(?:-->|\Z)', lambda m: '\n' * m[0].count('\n'), text, flags=re.S)
    fence = None
    for line in text.splitlines():
        marker = re.match(r'^ {0,3}(`{3,}|~{3,})(.*)$', line)
        if marker:
            char, size = marker[1][0], len(marker[1])
            if fence is None:
                fence = (char, size)
                continue
            if char == fence[0] and size >= fence[1] and not marker[2].strip():
                fence = None
                continue
        if fence is None:
            yield line

def read_record(path, relative):
    # O_NOFOLLOW also closes the file-symlink race; nonregular records are skipped.
    descriptor = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(descriptor, 'rb') as stream:
        if not stat.S_ISREG(os.fstat(stream.fileno()).st_mode):
            return
        raw = stream.read(MAX_RECORD + 1)
    if len(raw) > MAX_RECORD:
        # A bounded header can conclusively exclude an unrelated large record.
        for line in visible_lines(raw.decode('utf-8', errors='replace')):
            if re.match(r'^[ \t]*Project[ \t]*:', line, re.I):
                break
            if re.match(r'^##[ \t]+', line):
                return
        raise ValueError('tasks.md exceeds 1 MiB; bounded read cannot publish or exclude its declaration')
    text = raw.decode('utf-8')
    top, current, sections = True, None, {}
    for line in visible_lines(text):
        heading = re.match(r'^##[ \t]+(.+?)\s*#*$', line)
        if heading:
            top = False
            title = re.sub(r'\s+', ' ', heading[1].strip().lower())
            key = {'outcome': 'outcome', 'blocker': 'blocker', 'blockers': 'blocker',
                   'open gates': 'blocker', 'blocker/open gates': 'blocker',
                   'blocker / open gates': 'blocker', 'next': 'nextStep',
                   'next action': 'nextStep', 'next step': 'nextStep'}.get(title)
            current = key if key not in sections else None
            if current is not None:
                sections[current] = []
            continue
        if top and re.match(r'^[ \t]*Project[ \t]*:', line, re.I):
            declaration = dict(record=relative, project=None, sections=sections)
            declarations.append(declaration)
            if not line.startswith('Project: '):
                errors.append(relative + ': Project must be one top-level Project: JSON line before the first ## heading')
            elif len(line.encode('utf-8')) > MAX_LINE:
                errors.append(relative + ': Project line exceeds 16 KiB')
            else:
                try:
                    declaration['project'] = metadata(line[len('Project: '):])
                except (ValueError, RecursionError) as exc:
                    errors.append(relative + ': ' + str(exc))
            continue
        if current is not None:
            sections[current].append(line)

try:
    changes = root / 'openspec' / 'changes'
    # Never traverse a symlinked input directory, record, archive or declared lane.
    if not (root / 'openspec').is_symlink() and not changes.is_symlink() and changes.is_dir():
        with os.scandir(changes) as entries:
            directories = []
            for entry in entries:
                if entry.name != 'archive' and entry.is_dir(follow_symlinks=False):
                    directories.append(entry.name)
                    if len(directories) > MAX_DIRS:
                        raise ValueError('more than 4096 current change directories')
        for name in sorted(directories):
            path = changes / name / 'tasks.md'
            relative = str(path.relative_to(root))
            if path.is_symlink() or not path.is_file() or path.parent.is_symlink():
                continue
            try:
                read_record(path, relative)
            except (OSError, UnicodeError, ValueError) as exc:
                errors.append(relative + ': ' + str(exc))
except (OSError, ValueError) as exc:
    errors.append(str(exc))

if len(declarations) > 1:
    result['status'] = 'conflict'
    errors.insert(0, 'multiple Project declarations: ' + ', '.join(item['record'] for item in declarations))
elif errors:
    result['status'] = 'invalid'
elif declarations:
    declaration = declarations[0]
    result['record'], result['project'] = declaration['record'], declaration['project']
    result['isAuthoritativeLane'] = result['project']['lane'] == str(root)
    result['status'] = 'declared' if result['isAuthoritativeLane'] else 'redirect'
    if result['isAuthoritativeLane']:
        for key in ('outcome', 'blocker', 'nextStep'):
            result[key] = '\n'.join(declaration['sections'].get(key, [])).strip() or None
result['errors'] = errors
if args.json or args.format == 'json':
    print(json.dumps(result, indent=2, ensure_ascii=True))
else:
    print('Project status: ' + result['status'])
    if result['project']:
        print('Project: ' + result['project']['id'] + '\nState: ' + result['project']['state'] + '\nLane: ' + result['project']['lane'])
    for error in errors:
        print('Error: ' + error)
    print(result['evidenceLimit'])
sys.exit(1 if result['status'] in ('invalid', 'conflict') else 0)
PROJECT_STATUS
    fi
done
# END PROJECT STATUS VIEW
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
exec python3 - "$repo_root" "$@" 3<&0 <<'PARSER'
import argparse
from datetime import datetime
from uuid import UUID
import json
import os
from pathlib import Path
import re
import sys

p = argparse.ArgumentParser(description='Read tasks.md; check consistency, not runtime truth.')
p.add_argument('--change', action='append')
p.add_argument('--format', choices=('text', 'json'), default='text')
p.add_argument('--json', action='store_true')
p.add_argument('--all', action='store_true', help='Explicit derived overview; never writes a registry')
p.add_argument('--record-stdin', action='store_true', help='Read a record supplied from the Git index')
for flag in ('check-record', 'check-complete', 'check-preservation', 'quiet'):
    p.add_argument('--' + flag, action='store_true')
root = Path(sys.argv[1])
a = p.parse_args(sys.argv[2:])
if a.change is not None:
    if len(a.change) != 1:
        p.error('Exactly one --change is allowed')
    a.change = a.change[0]
if a.json:
    a.format = 'json'
if sum((a.check_record, a.check_complete, a.check_preservation)) > 1:
    p.error('Choose exactly one consistency check')
if a.all and a.change:
    p.error('--all and --change are mutually exclusive')
if a.record_stdin and (not a.change or a.all):
    p.error('--record-stdin requires one --change')
changes = root / 'openspec' / 'changes'
if a.change and not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._-]*', a.change):
    p.error('Invalid change id; use one direct openspec/changes/<id> name')
ids = [a.change] if a.change else sorted(x.name for x in changes.iterdir()
    if x.name != 'archive' and x.is_dir() and (x / 'tasks.md').is_file()) if changes.is_dir() else []
if not a.change and len(ids) > 1 and not a.all:
    p.error('Multiple current records; pass --change <id> or explicitly request --all')
if not ids and (a.check_record or a.check_complete or a.check_preservation):
    p.error('No current tasks.md record; name the intended change')

def section_key(title):
    s = re.sub(r'\s+', ' ', title.strip().lower())
    if re.fullmatch(r'blockers?\s*/\s*open gates', s):
        return 'blocker'
    if s.startswith('scope'):
        return 'scope'
    return {'acceptance criteria': 'acceptance', 'next action': 'next', 'next step': 'next',
            'blockers': 'blocker', 'open gates': 'blocker'}.get(s, s)

def strand_header(raw):
    def unique(items):
        data = dict(items)
        if len(data) != len(items):
            raise ValueError('duplicate JSON key')
        return data

    def strings(obj, keys):
        if not isinstance(obj, dict) or any(not isinstance(obj.get(k), str) or not obj[k].strip() for k in keys):
            raise ValueError('expected nonempty strings for ' + ', '.join(keys))

    def utc(value):
        if datetime.strptime(value, '%Y-%m-%dT%H:%M:%SZ').strftime('%Y-%m-%dT%H:%M:%SZ') != value:
            raise ValueError('expected UTC YYYY-MM-DDTHH:MM:SSZ')

    def invalid_number(token):
        raise ValueError('invalid JSON number: ' + token)

    data = json.loads(raw, object_pairs_hook=unique, parse_constant=invalid_number)
    strings(data, ('name', 'kind', 'state', 'headline', 'headline_at', 'chat_id', 'chat_name'))
    strings(data, [k for k in ('branch', 'worktree') if k in data])
    state = data['state']
    if data['kind'] not in ('release', 'bugfix', 'change') or state not in ('running', 'waiting', 'needs_martin', 'done'):
        raise ValueError('unknown kind or state')
    utc(data['headline_at'])
    if not re.fullmatch(r'codex://threads/[0-9a-fA-F-]{36}', data['chat_id']):
        raise ValueError('expected codex://threads/<UUID>')
    uuid = data['chat_id'].split('/')[-1]
    if str(UUID(uuid)) != uuid.lower():
        raise ValueError('invalid thread UUID')
    if ('waiting_on' in data) != (state == 'waiting') or ('needs_martin' in data) != (state == 'needs_martin'):
        raise ValueError('waiting_on or needs_martin does not match state')
    if state == 'waiting':
        strings(data, ('waiting_on',))
    if state == 'needs_martin':
        request = data['needs_martin']
        strings(request, ('type', 'question', 'since'))
        if request['type'] not in ('decision', 'review', 'answer'):
            raise ValueError('unknown question type')
        utc(request['since'])
    return data

def record(change):
    path = changes / change / 'tasks.md'
    if a.record_stdin:
        text = os.fdopen(3, encoding='utf-8').read()
    else:
        if path.is_symlink() or path.parent.is_symlink() or not path.is_file():
            raise ValueError(f'{change}: a regular tasks.md is required')
        if path.resolve().parent.parent != changes.resolve():
            raise ValueError(f'{change}: record escapes openspec/changes')
        text = path.read_text(encoding='utf-8')
    sections, meta, errors, all_boxes, visible = {}, {}, [], [], []
    if text.count('<!--') != text.count('-->'):
        errors.append('unclosed or unmatched HTML comment')
    text = re.sub(r'<!--.*?(?:-->|\Z)', '', text, flags=re.S)
    current, fence, strand = None, None, None
    for line in text.splitlines():
        marker = re.match(r'^\s*(`{3,}|~{3,})', line)
        if marker:
            char, size = marker[1][0], len(marker[1])
            if fence is None:
                fence = (char, size)
            elif char == fence[0] and size >= fence[1]:
                fence = None
            continue
        if fence:
            continue
        if re.match(r'^\s*Strand\s*:', line, re.I):
            if current is not None or strand is not None or not line.startswith('Strand: '):
                errors.append('expected one Strand: JSON line before the first section')
            else:
                try:
                    strand = strand_header(line[len('Strand: '):])
                except (ValueError, RecursionError) as exc:
                    errors.append('invalid Strand: ' + str(exc))
            continue
        visible.append(line)
        heading = re.match(r'^##\s+(.+?)\s*#*$', line)
        if heading:
            current = section_key(heading[1])
            if current in sections:
                errors.append(f'duplicate section: {current}')
            sections.setdefault(current, [])
            continue
        if current is not None:
            sections[current].append(line)
        else:
            field = re.match(r'^(Status|State|Orchestration):\s*(.*?)\s*$', line, re.I)
            if field:
                key = field[1].lower()
                if key in meta:
                    errors.append(f'duplicate field: {key}')
                meta[key] = field[2].lower()
        box = re.match(r'^\s*[-*]\s+\[([ xX~])\]\s+(.+)', line)
        if box:
            all_boxes.append(box[1].lower() == 'x')
    if fence:
        errors.append('unclosed fenced block')
    required = ('outcome', 'acceptance', 'verification', 'next')
    # Preserve the old contract for records without a Strand header.
    for key in required + (() if strand else ('scope', 'tasks')):
        if not any(line.strip() for line in sections.get(key, [])):
            errors.append(f'missing nonempty ## {key.title()}')
    def boxes(key):
        return [m for line in sections.get(key, [])
                if (m := re.match(r'^\s*[-*]\s+\[([ xX~])\]\s+(.+)', line))]
    criteria, tasks = boxes('acceptance'), boxes('tasks')
    if not criteria:
        errors.append('Acceptance requires explicit checklist criteria')
    if 'tasks' in sections and not tasks:
        errors.append('Tasks requires at least one checklist item')
    # Checkboxes and exit codes work across languages. Recognize historical
    # status declarations without attempting to interpret arbitrary prose.
    checks, unresolved = {}, False
    pending = (r'pending|waiting|blocked|not (?:yet )?(?:run|verified|executed)|'
               r'steht (?:noch )?aus|ausstehend|fehlgeschlagen|blockiert|noch offen|nicht ausgeführt')
    negative = rf'(?:{pending}|failed|failure)'
    label = r'(?:Status|State|Result|Verification):\s*|(?:CI|review|deployment|runtime|Test|Prüfung)(?::\s*|\s+(?:is\s+)?)'
    for line in sections.get('verification', []):
        text = re.sub(r'^\s*[-*]\s*(?:\[[xX ~]\]\s*)?', '', line).strip()
        item = re.match(r'^(?:Test|Check):\s*(.*)$', text, re.I)
        if item:
            text = item[1]
            result = re.fullmatch(r'(.+?)\s+exit\s+([0-9]+)[.!]?', text)
            if result:
                checks[result[1]] = int(result[2])
                continue
            if (not text or re.match(rf'(?:{pending})\b|(?:failed|failure)(?:[.!:]|$)', text, re.I)
                    or re.search(r'\b(?:pending|waiting|not (?:yet )?(?:run|verified|executed)|failed|failure)[.!]?$', text, re.I)):
                unresolved = True
        if re.match(rf'^(?:{label}){negative}\b', text, re.I) or re.fullmatch(rf'{negative}[.!]?', text, re.I):
            unresolved = True
    states = set(meta.values())
    terminal = {'done', 'complete', 'completed', 'ready_for_archive'}
    known = terminal | {'ready_for_verify', 'open', 'in_progress', 'active_write', 'external_wait', 'user_action_pending', 'parked', 'blocked', 'waiting', 'checkpointed'}
    if strand and states:
        errors.append('replace legacy Status/State/Orchestration fields when adopting Strand')
    if states - known:
        errors.append('unknown explicit status/orchestration state')
    completion = list(errors)
    if not all(all_boxes):
        completion.append('unchecked checklist items remain; pending CI/user action is not completion')
    if any(code != 0 for code in checks.values()):
        completion.append('Verification records a failed command result')
    if unresolved:
        completion.append('Verification explicitly records an unresolved failed/pending/unexecuted result')
    if states - terminal:
        completion.append('record explicitly remains open, waiting, blocked, parked or active')
    next_step = '\n'.join(sections.get('next', [])).strip()
    terminal_next = bool(re.fullmatch(r'(?:[-*]\s*)?(?:none|-|nichts mehr zu tun|no (?:required|further) work(?: remains)?|nothing remains|required work complete)[.!]?', next_step, re.I))
    if not terminal_next:
        completion.append('Next must indicate no remaining action (use - or None.)')
    blocker_lines = sections.get('blocker', []) + [line for line in visible if re.match(r'^\s*(?:[-*]\s*)?(?:Blocker|Open gates):', line, re.I)]
    blocker = '\n'.join(dict.fromkeys(blocker_lines)).strip()
    if blocker and not re.fullmatch(r'(?:[-*]\s*)?(?:(?:Blocker|Open gates):\s*)?(?:none|-|keine|no (?:open )?(?:gates|blockers))[.!]?', blocker, re.I):
        completion.append('an explicit blocker/open gate remains')
    if strand:
        if strand['state'] != 'done':
            completion.append('open Strand state: ' + strand['state'])
        elif completion:
            errors.append('Strand done conflicts with record: ' + '; '.join(completion))
    complete = not completion
    preservation = list(errors)
    if not blocker:
        preservation.append('Preservation requires explicit ## Blocker or Blocker: (None is allowed)')
    if terminal_next or not next_step or re.fullmatch(r'(?:todo|tbd|pending|continue|complete remaining tasks)[.!]?', next_step, re.I):
        preservation.append('Preservation requires a concrete nonterminal Next action')
    if complete:
        preservation.append('Record is complete; use change-done, not an incomplete checkpoint')
    waiting = states & {'external_wait', 'user_action_pending', 'parked', 'blocked', 'waiting'}
    tc = sum(m[1].lower() == 'x' for m in tasks)
    ac = sum(m[1].lower() == 'x' for m in criteria)
    if strand or errors:
        state = 'draft' if errors else strand['state']
    elif waiting:
        state = next(v for v in ('external_wait', 'user_action_pending', 'blocked', 'waiting', 'parked') if v in waiting)
    elif complete:
        state = 'ready_for_archive'
    elif tc == len(tasks) and ac == len(criteria):
        state = 'ready_for_verify'
    else:
        state = 'active_write' if 'active_write' in states else 'in_progress'
    return dict(change=change, strand=strand, blocker=blocker, record=str(path.relative_to(root)), state=state,
                tasks_total=len(tasks), tasks_complete=tc, acceptance_total=len(criteria), acceptance_complete=ac,
                verification_results=checks, next_step=next_step, complete=complete,
                record_errors=errors, completion_errors=completion, preservation_errors=preservation,
                evidence_limit='Consistency of declared results only; no test, CI, review or runtime is executed or attested here.')
try:
    records = [record(change) for change in ids]
except (OSError, UnicodeError, ValueError) as exc:
    p.exit(1, f'{exc}\n')
failed = False
for r in records:
    key = ('completion_errors' if a.check_complete else 'preservation_errors' if a.check_preservation else 'record_errors' if a.check_record else None)
    if key and r[key]:
        failed = True
        print(r['change'] + ': ' + '; '.join(r[key]), file=sys.stderr)
if not a.quiet:
    if a.format == 'json':
        print(json.dumps(records if a.all else records[0] if records else dict(change='', state='no_change', next_step='No current change record'), indent=2))
    elif not records:
        print('Change: none\nState: no_change\nNext: No current change record')
    else:
        for r in records:
            if r['strand']:
                print(r['strand']['headline'])
                if r['state'] == 'waiting':
                    print("Waiting on: " + r['strand']['waiting_on'])
                elif r['state'] == 'needs_martin':
                    print("Question: " + r['strand']['needs_martin']['question'])
            if r['record_errors']:
                print("Record issues: " + "; ".join(r['record_errors']))
            print(f"Change: {r['change']}\nState: {r['state']}\nTasks: {r['tasks_complete']}/{r['tasks_total']}\nAcceptance: {r['acceptance_complete']}/{r['acceptance_total']}\nNext: {r['next_step']}")
        if a.check_complete and not failed:
            print('Done consistency gate passed. Declared results were not executed or independently attested by this command.')
sys.exit(1 if failed else 0)
PARSER
