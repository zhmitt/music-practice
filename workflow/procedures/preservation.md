# Preservation and handoff

Goal: another authorized owner can resume exact work without losing changes,
repeating real effects or confusing unfinished work with completion.

Ordinary coherent commits save progress; use Change-Id and a focused Test when
applicable. They need no status/report/registry/NEXT synchronization.

For a durable incomplete handoff, writing-claim release, material rescope or wait
that needs resume state, update the one owning tasks.md with actual branch/HEAD
or artifact reference, completed work/checks, Blocker/Open gates, exact Next,
released files/resources and receiving/continuing owner. Stage that record with
`Workflow-Checkpoint: <id>`. The checkpoint checker reads that staged record;
it neither requires all acceptance to pass nor establishes Done. Preserve old
failures, quarantines, consumed permissions and pending external operation ids.

Use one owner per branch/index and let the existing tool manage its worktree.
Do not rebind another active chat's checkout or create a second worktree for the
same line of work. Verify actual cwd and index before transfer. A durable local
commit or explicit owned artifact can preserve work; a push still needs authority.
A name in a handoff is not an acknowledged transfer of an active operation.

Only current writers consume capacity. A preserved wait, parked change or read-only
review does not freeze independent product work. Release actual write ownership
explicitly, without a separate registry state machine.

Cleanup needs user authority for exact targets, known ownership, secured unique
commits and index/dirty work, no live owner/operation or diagnostic need, and
proof that removal loses nothing. Task archival and worktree deletion are separate
operations. Never force-remove/reset/clean foreign work, invent chat ids or delete
branches automatically. An eligibility helper is not deletion or authorization.

## Project storage

Goal: retain the work and evidence that are still needed without allowing
reproducible project artifacts to consume the disk indefinitely.

Before an allocating operation, account for its complete additional disk peak:
retained outputs/cache growth, temporary copies/extraction, simultaneous lifetimes,
filesystem overhead and a justified operating margin. Check each actual
filesystem independently; add simultaneous requirements on the same filesystem.
Existing occupied files are already reflected in available space. A free-space
observation is not an exclusive reservation; recheck at allocation/effect
boundaries and retain bounded writes. Never infer future sharing or freed space
without evidence. A cache quota needs an explicit purpose and derivation; merely
testing that a numeric limit is enforced does not justify the number.

Before creating a large copy, use the existing work record to identify its
consumer, canonical source and release condition. Use the checked artifact at
its existing CI, build or provider location unless a consumer needs a local
copy. Keep only the local working copy needed for that operation and release it
at its agreed endpoint. Keep the compact result and source identity; retain
required original bytes where recovery or audit can actually retrieve and verify
them within the required time. An expiring CI artifact is a handoff, not a
durable rollback source. Do not create another record or retention mechanism.

### Local artifact lifetime

Install dependencies when a checkout needs them. Keep its lockfile and use the
package manager's existing shared store. Keep installations local to their
checkout. When a consumer still links into a different checkout's install,
preserve that dependency until the consumer finishes or its independent
installation is proven. Release the reproducible installation as a group when
its last real consumer is done.

Have the existing build or release caller own one exact working directory and
build directly into it when supported. Give test builds their own path. Remove
disposable test output after the run, including on failure. For release scratch,
wait for the native operation and its consumers to finish. Preserve current
artifacts, the recovery input and the specific evidence needed for open failures.
A cleanup error after a successful effect leaves that effect settled. Record
the exact leftover for later cleanup and keep the existing release result.
Record peak additional disk use and the bytes kept after the first normal use
of a changed producer. Measure free space on the filesystem before and after an
actual retirement, separately from the size of the paths removed.

### Retention and maintenance

End retention when the purpose ends. For each affected release target, keep
the current artifact and configuration and one verified, named predecessor.
Release the old predecessor once its replacement is verified. Keep compact
historical results, identities and checksums. Retain older original bytes
only for a named recovery need, an open investigation or a documented
retention obligation, with an end condition. Once those needs are resolved,
retire the exact obsolete payloads under the owner's cleanup authority.

At terminal handoff, release owned disposable intermediates when authorized and
safe. A user-authorized periodic pass uses the same rules and existing tools,
not another daemon, validator, per-edit inventory or per-project automation.
Include registered project folders, associated worktrees and explicitly mapped
project artifacts under Codex output/visualization locations. Measure metadata
and sizes first, deepen only the largest directories, and do not follow links
or count shared storage twice. Do not read secret or customer payloads to size
directories. Report logical/allocated sizes separately from actual free-space
change when the filesystem shares blocks.

Automatic removal is limited to exact, project-owned, reproducible build/test
caches or terminal intermediates whose producing operation is finished, which
have no active reader/writer, retained reference or diagnostic purpose, and whose
recreation inputs remain available. Age, a filename, a clean Git status or an idle
chat alone proves none of those facts. Recheck identity, ownership, references and
operation state immediately before removing each bounded target; never use broad
wildcard deletion, follow symlinks or cross into a shared cache/store. No process
is stopped or live checkout altered to make it eligible.

Preserve source, index/dirty/untracked work, unique commits, configuration,
credentials, sessions/chat history, skills, automations, active artifacts,
accepted release/rollback payloads and required audit/legal/customer records.
Codex output directories are not disposable merely because Codex created them.
Use the existing managed-worktree archive mechanism only with the required
ownership/preservation authority; do not manually delete worktree internals.
Ambiguous or uniquely valuable artifacts stay and are reported once with the
specific retention decision needed. Reuse established decisions until their
inputs change, rather than asking again each week.

Large unresolved consumers are work to resolve, not a permanent keep category.
When the user authorizes coordination, ask the existing project owner for exact
current/rollback/diagnostic consumers, the canonical copy to retain, obsolete
materializations to retire and the condition for releasing temporarily kept
data. Reuse one pending request and its answer; do not wake the same owner again
on every pass or start unrelated product work. An open release, an idle chat or
an `evidence` folder label alone does not establish a retention requirement.
Missing ownership blocks only that target, not classification of other projects.

Preserve required compact acceptance/intent/failure/source-provenance records;
decide separately whether their bulk environments, package stores, duplicate
models, source extractions and raw payloads must remain locally replayable.
Prove any claimed replacement copy and preserve required immutable path/identity
bindings before consolidation. Do not silently convert a retained raw proof into
a link to a missing file or claim future reproducibility as an existing rollback.
Use project owners' existing retention/deletion mechanisms at their real boundary.

Implement consolidation in the existing producer and its real callers. Several
targets needing identical bytes do not require several permanent copies: retain
one verified payload and preserve each target's distinct identity, authority and
receipt binding. Cold unique payloads may use one verified lossless archive when
their required consumers can recover the original bytes; verify its complete
contents before retiring expanded copies. Preserve required signatures, paths,
provenance and recovery availability rather than silently changing their meaning.
Do not keep a new archive and all superseded materializations indefinitely.

Use the latest maintenance view to carry unresolved large roots and owner
answers across passes, together with baseline sizes and observed growth. After
each materialized build/release keep only the concrete needed artifacts and
give disposable intermediates a terminal cleanup condition. Reuse a valid
shared input rather than creating another whole copy. Do not empty useful hot
development caches merely to achieve a deletion count; consider rebuild cost,
actual disk pressure and the next planned consumer. Escalate a concrete unresolved
retention/capacity decision once when it blocks useful reclamation; do not report
the same large unclassified directories indefinitely as successful maintenance.

Keep one compact latest result in the owning maintenance record: time, roots
covered/omitted, largest consumers, exact removed targets and reason, measured
free-space change, kept/blocked items and next action. Replace the prior current
view; do not accumulate raw inventories, copied logs or new evidence bundles.
