# AGENTS.md - OpenSpec Hybrid Workflow

This repository uses an OpenSpec-first hybrid workflow.

Optional tools are documented in [docs/tool-candidates.md](docs/tool-candidates.md);
listing one does not authorize installation or rollout.

# Shared delivery core

## One record, three stages

The goal is to deliver an accepted useful change safely with the least repeated work.

1. **Develop:** inspect actual cwd, branch/HEAD, index and dirty ownership; read
   this contract and the selected change once. For non-trivial work keep one
   `openspec/changes/<id>/tasks.md` with Outcome, a few concrete Acceptance
   checkboxes, Scope/non-goals, short Tasks, actual Verification and Next action.
   Tiny restorative fixes, comments and typos need no change scaffolding.
   Implement the smallest useful slice and run its focused checks. An ordinary
   commit saves progress; it is not integration, release or completion approval.
2. **Integrate:** the integration owner checks the exact candidate against agreed
   acceptance, affected contracts and appropriate regression checks. Reuse valid
   results for unchanged dependencies. Record actual commands/results and limits
   once in the owning record; link existing CI/artifacts instead of copying them.
   Check the changed user path through its actual callers and dependencies early,
   including required runtime flags, data indexes, consumers and transport limits.
   Before costly CI or a personal release handoff, check actual prerequisites
   through the effect caller's read-only path under its actual execution environment:
   invocation/interpreter (including shell/container defaults), configuration,
   access, capability and failure propagation. Script existence or a wrapper's
   assumed environment is not evidence. Run control gates and actual prerequisites
   before dependent expensive jobs; stop that path on failure. Run independent
   checks in parallel; final acceptance still requires all applicable results.
3. **Release effects:** before a deploy, migration or provider operation, verify
   authority, exact target/candidate/configuration, relevant positive and negative
   outcomes, recovery and bounded execution. Existing Production, IAM/secrets,
   payment, privacy, legal, integrity and irreversible-action controls stay at
   their actual effect boundary. Saving a commit never grants those permissions.

## Evidence and completion

- Tests prove only what they exercise. A utility must be connected to its actual
  caller; a provider response alone does not prove a usable customer journey.
  Acceptance needs evidence on the relevant candidate, including environment and
  frontend/configuration identities where those affect the result.
- Select checks for the changed slice: a focused check for isolated reversible
  work; affected acceptance/regression checks for normal behavior; relevant
  independent review, negative cases and environment evidence for concrete
  security/privacy/payment/legal/data-integrity/Production risks. Broad product
  labels alone never require a full suite or another worker.
- Rerun a check only when its attested dependency changed, it failed, or a real
  unresolved risk requires it. A new commit hash caused solely by documentation
  does not itself invalidate unchanged test inputs. Reuse trusted results for
  unchanged dependencies; refresh mutable effect conditions at their effect boundary.
  Immutable audit, professional judgment and time/identity-bound permissions still apply.
- Mark acceptance/tasks complete only from actual results. The optional
  `workflow/scripts/change-done.sh --change <id>` checks record consistency;
  it does not judge evidence sufficiency or execute tests. `Workflow-Complete: <id>`
  requests that check for the committed record; no preceding manual call is needed.
  Pending CI/review/runtime acceptance remains pending. Only that explicit trailer
  invokes the commit completion gate; checkbox state or supporting-record edits
  never turn an ordinary save into completion.
- Status, registry, NEXT-SESSION, reports, verification files, agent-role logs and
  milestone bundles are not additional mandatory truth. Historical files remain
  history; optional views are derived. Do not run synchronization or scaffolding
  after every edit. No opt-in or parallel legacy validator governs new work.

## Ownership, scope and continuation

- At session start, fetch origin and compare the checkout with its upstream.
  If local main is behind or has diverged from origin/main, report it before
  writing and do not build new work on a diverged base. If origin or upstream
  cannot be checked, report that limitation rather than assuming it is current.
- Before ending a session or handing off, list commits not on origin (branch,
  count and subjects). Ask the owner once for push authority, or record in the
  owning tasks.md why they stay local. Reuse an existing pending request;
  never end silently with unpushed commits.
- After an owned work branch is merged into main and pushed, remove its worktree
  and delete the branch in the same task unless it holds unmerged work. Apply
  existing ownership, preservation and managed-worktree cleanup safeguards;
  this is owned cleanup, not general tidying.

- Main owns outcome, integration and the shared Git index. Default to the primary
  main checkout; verify actual loaded instructions and record any temporary lane.
  Never rebind a live checkout to manufacture that default. Preserve unrelated
  dirty/index work; stage exact owned paths/hunks, never broad add/reset/clean.
  One responsible change may atomically update supporting records or move the
  project declaration; those edits do not create additional implementation owners.
- Use native workers when disjoint parallel work, expertise or independent
  judgment or context isolation benefits delivery. Main keeps outcome and
  integration responsibility and continues after results return. Tiny coherent
  actions can stay local. For worker selection and dispatch read delegation.md
  below: use scoped fresh context and actual dependencies, no compulsory role
  roster, model tier, visible chat or separate worktree.
- Only current writers consume a writing lane. Serialize overlapping files,
  shared index and external resources. A parked change or CI wait does not freeze
  independent product work. New findings default to follow-up, not extra tasks.
  Optional maintenance blocks delivery only for an actual shared resource conflict
  or a dependency needed for safe recovery.
- After two failed approaches, two unplanned fixes or three commits without
  acceptance progress, reconsider the simplest path. Replace superseded scope
  in the same record; do not append a second process or reset-script ritual.
  Keep only controls tied to an agreed outcome or concrete risk. Do not assume
  seamless availability, exact equality of naturally changing state, or a new
  release controller is required. Reuse the existing path across environments
  while preserving their distinct configuration, permissions and human gates.
- Choose methods and tools for the task rather than prescribing a fixed sequence.
  Skills are optional aids unless the user or a concrete effect boundary requires
  them. Keep a rule only for an actual outcome or risk; do not turn each incident
  into a permanent instruction. Evaluate changes on normal delivery outcomes,
  rework and elapsed time in the existing record, not another benchmark platform.
- Continue authorized next actions after a worker or external operation ends;
  terminal monitoring is not delivery. Use one quiet owner/observer with bounded
  backoff and timeout, never duplicate polling. Recurring monitors require an
  explicit user request. Do not promise continuation across a stopped runtime.
- Before a real handoff/wait, preserve the exact candidate, result/blocker, open
  gates and next action in the owning record. A durable incomplete-work commit
  uses `Workflow-Checkpoint: <id>` and that staged record; no six-file bundle.
  Checkpoints preserve work and never imply Done. Do not cancel or restart an
  operation merely to adopt this process.

## Authority and communication

- Authority is the intersection of user scope, repository rules and actual runtime
  capability. Production, IAM/secrets/permissions, real payments, new/unbounded
  cost, public communication, irreversible deletion, material scope expansion and
  push/merge require explicit authority. A bounded non-production authorization
  covers only its named target and allowed chain, never these exclusions by default.
- Execute already-authorized recovery. Ask only for an actual human decision or
  unavailable required capability; reuse existing decisions. A denial does not
  authorize another method across the same boundary. Native controls always apply.
  Prepare authority for the complete concrete acceptance journey, including its
  mail/provider effects, once; do not fragment it into predictable per-step asks.
- Search narrowly with rg, read changed dependencies rather than full histories,
  and return concise results. Keep large logs in owned artifacts. A worker returns
  changed paths, actual checks/results, limits and any blocker; no mandatory prose
  labels or role-age telemetry. Main verifies concrete discrepancies, not the
  same investigation again by default.
  Cross-session messages are for a needed decision, resource conflict, assistance
  or agreed completion; routine documentation-only progress stays in its record.
- Cleanup requires exact ownership, preserved unique/index/dirty work, no active
  owner/operation or diagnostic need, and actual cleanup authority. Never force
  removal, archive chats or delete worktrees merely to tidy process state.
- Keep project storage bounded by actual filesystem capacity and the complete
  operation's additional peak, not an unexplained cache-size quota. At terminal
  handoff and during authorized periodic maintenance, apply the storage rules in
  `workflow/procedures/preservation.md`, including project-owned Codex artifacts.

## File-based project overview

Change owners update their existing owning `tasks.md` at a meaningful result,
blocker or handoff, with actual Verification, Blocker and Next; no per-edit report.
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
own work records without a second project declaration.

`workflow/scripts/phase-status.sh --project --format json` is an optional read-only
view. Missing/invalid/conflicting declarations remain unknown or conflicted;
stale Primarys and file mtimes cannot replace a named lane. Readers follow only
approved repository/lane/context mappings. Active views include `active`/`waiting`;
`paused`/`done`/`dropped` keep their history. No second status file, registry,
commit gate, source execution or agent wake-up is required. Declared status never
attests approval, tests, deployment or live acceptance.

## Conditional details — read only for the action

| Action | Procedure |
| --- | --- |
| Startup, integration or external-result continuation | workflow/procedures/execution-ownership.md |
| Useful worker dispatch | workflow/procedures/delegation.md |
| External effects or a capability/authority gap | workflow/procedures/authority.md |
| Local build or release artifacts, handoff, durable checkpoint or cleanup | workflow/procedures/preservation.md |
| Final verification, archive or hook maintenance | workflow/procedures/verification.md |
| Scope change or candidate-bound release evidence | workflow/procedures/scope.md |
| Adapter or starter customization | workflow/procedures/adapters.md |


## Product-Specific Constraints

- ToneTrainer is a practice companion, not a teacher replacement.
- Feedback should stay descriptive and confidence-oriented, not punitive or gamified.
- Pitch, rhythm, and progress features must work for young learners and returning adults, not only advanced musicians.
- Because the repository currently contains product specs and mockups rather than a full runtime, changes must distinguish clearly between product intent, prototype UI, and implemented behavior.
