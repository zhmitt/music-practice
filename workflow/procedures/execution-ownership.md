# Execution ownership

Goal: one accountable owner carries an exact change to acceptance without
collisions, repeated investigation or abandoned operations.

Check actual cwd/root, branch/HEAD, index, dirty ownership and loaded instruction
baseline before writing or integrating. Keep Main anchored at the primary main
checkout; record a temporary lane and its safe return. A project label is not
proof of checkout state. An instruction update must reach the actual working
lane and be read before dependent writes.

Main owns the shared index and integration. Workers edit only their assigned
files/resources; separate indices are used only for concrete isolation. Delegate
when elapsed time, expertise or independent judgment benefits the outcome, not
to satisfy a role roster. Serialize overlapping writes and external resources.

For an external wait record in the owning change: exact operation/candidate,
continuation owner, authoritative status source, bounded cadence/timeout and
next action on success/failure/timeout. Reuse one observer and keep unchanged
states quiet. Main continues useful work or waits for that result; no duplicate
poller or routine log reread. A native worker is not a durable scheduler.
Recurring monitors require explicit user request.

A terminal result triggers the already-authorized next action or an exact real
blocker and resume trigger. Do not restart/cancel an operation to ease observation.
An authorization boundary at push/deploy does not block independent local repair.
If the runtime must stop, preserve exact resume state and state that limitation;
do not claim unattended continuation or completed delivery.

A safe local fast-forward needs existing integration authority, exact clean
owned target, verified ancestry and no conflicting writer. Divergence needs
scoped reconciliation, not a blanket merge. Ambiguous ownership blocks only
the affected write/integration/cleanup, not unrelated product work.

## Lifecycle review

When a recurring timeout, retry, or contradictory status leaves the next action
unclear, Main or the designated orchestrator investigates the affected transition.
The [State Machine Auditor](../../.codex/skills/state-machine-auditor/SKILL.md)
is an optional aid, not a required extra review. Give a useful review
one lifecycle, the exact source revision, and the observed failure. Reuse
existing evidence that already answers the question. Main can review the path
directly or ask a scoped independent reviewer when that adds value. Keep the
finding and smallest justified next action in the owning change or current task.

## Starting and closing a checkout

Fetch origin at startup. Compare actual HEAD with upstream and local main with
origin/main. Report unavailable comparisons and any behind or divergent main
before writing. Never build on a diverged base. Do not rebind a live checkout.
Use the primary main checkout by default. Record a temporary lane and safe return.
Before handoff list branches, counts and subjects for commits missing on origin.
Ask once for push authority or record why they remain local. Reuse pending requests.
After an owned branch has been merged to main and pushed, remove its worktree and
branch in the same task only after verifying ownership, no unmerged work, managed
workspace rules and the preservation safeguards. Never force cleanup.

## File-based project overview

Each distinct work strand across chats owns exactly one
`openspec/changes/<folder-id>/tasks.md`; chats working on the same outcome reuse
that record. The folder name is its ID, with no separate ID field or strand list.
Put exactly one top-level `Strand: {JSON}` line before the first `##` heading:

- Required keys: `name` (short), `kind` (`release`, `bugfix` or `change`), `state`
  (`running`, `waiting`, `needs_martin` or `done`), `headline` (one sentence),
  `headline_at` (UTC `YYYY-MM-DDTHH:MM:SSZ`), `chat_id`
  (`codex://threads/<UUID>`) and `chat_name` (the owning chat's name).
- Optional keys: `branch` and `worktree`. Only `waiting` requires and includes
  `waiting_on` (short text). Only `needs_martin` requires and includes
  `needs_martin`: an object with `type` (`decision`, `review` or `answer`),
  `question` (a concrete sentence) and `since` (the same UTC timestamp format).

The strand owner updates this line at a result, blocker, handoff or question;
`headline_at` timestamps that headline. Set `done` only after actual acceptance;
archiving removes the strand from the active view. Existing projects adopt this
on their owner's next work, without a bulk rewrite. Replace old top-level
Status, State and Orchestration fields when adding Strand. This header is read from the
same record, not another registry, job, permission or completion gate.

Change owners update their existing owning `tasks.md` at a meaningful result,
blocker or handoff, with actual Verification and Next. Include Blocker when blocked or handing off.
Keep the current result, open acceptance and one Blocker/Next concise and easy to
find. Replace superseded instructions; link Git/CI/artifact history instead of
accumulating successive active plans or copying logs into the current record.
Main keeps exactly one current project declaration above the first section in
the authoritative lane's owning `openspec/changes/<id>/tasks.md`:

`Project: {"id":"scntsts/example-app","context":"scntsts","state":"active","lane":"/absolute/physical/repository-root","updatedAt":"2026-10-27T06:00:00Z"}`

These five keys are the complete metadata contract. `context` is explicitly
assigned `scntsts`, `aiio`, `personal` or `zhmitt`; `id` is `<context>/<repo-slug>`.
`state` is Main's project lifecycle: `active`, `waiting`, `paused`, `done` or
`dropped`. It never follows from change checkboxes, inactivity, CI or a commit.
`lane` names the actual physical working root; `updatedAt` is the last meaningful
declaration in UTC, not proof of execution or authority to win conflicts.
Main establishes it when a derived project joins the overview and moves it,
rather than copying it, when its owning record changes. Other changes keep their
own work records without a second project declaration. `Strand:` describes that
record's work; it never replaces or copies `Project:` per strand, and the five
project keys and lifecycle above remain unchanged.

`workflow/scripts/phase-status.sh --project --format json` is an optional read-only
view. Missing/invalid/conflicting declarations remain unknown or conflicted;
stale Primarys and file mtimes cannot replace a named lane. Readers follow only
approved repository/lane/context mappings. Active views include `active`/`waiting`;
`paused`/`done`/`dropped` keep their history. No second status file, registry,
commit gate, source execution or agent wake-up is required. Declared status never
attests approval, tests, deployment or live acceptance.
