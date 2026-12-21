# Verification and completion

Goal: establish that the agreed useful behavior works on the relevant candidate
and that concrete risks remain controlled.

Select actual checks for changed behavior and dependencies. A bug fix demonstrates
the defect and its correction where practical; a feature exercises the connected
entrypoint; a refactor checks affected contracts; a migration checks representative
data/integrity and recovery; security work tests relevant forbidden behavior;
a performance claim needs comparable measurements. Documentation/workflow changes
check their actual references/callers and affected positive/negative contracts.
These are evidence choices, not a mandatory artifact or worker roster.
Prefer behavior through the real caller over matching its source spelling.
For a concrete invariant, enforce it at the existing type, data or effect boundary
and check the relevant forbidden input or transition there. Expected results
must be independent of the implementation being checked. Extend existing cases
with boundary values or event sequences when those expose a real gap; use
generated cases only when they help that specific invariant. No new framework
or repository-wide suite follows from this guidance.
Retain source checks only for a concrete boundary not adequately exercised by
the behavior check. Before release, use existing read-only interfaces to check
the changed journey's actual environment dependencies and required access; do
not discover predictable index/flag/consumer/auth gaps after partial deployment.

Use existing tests/CI and bounded runtime acceptance. Independent judgment remains
required for the relevant consequential boundary. Passing unrelated tests, prose,
a URL, a checkbox, a fresh role log or a generated skeleton is not proof of
acceptance. Record exact candidate/command/result and unverified limits in the
owning tasks.md; link existing detailed artifacts without duplicating them.

Reuse valid evidence until an attested input, candidate dependency, environment
or required time/identity condition changes. Rerun affected checks only. CI/test
infrastructure changes still need their actual contract checked; a local fixture
does not prove an unexecuted remote or customer journey.
Use the existing deployment entry and provider result, then the relevant health,
negative-access and useful user outcome checks. A stateful migration may require
tested recovery and a fresh backup; an accepted interruption does not require a
seamless-handover system or repeated migration rehearsals. On failure record the
specific condition and observed value in existing output, not only a generic
assertion. Do not add a new evidence platform to diagnose the old one.

Completion requires actual acceptance and applicable checks, not another review
ritual. `workflow/scripts/change-done.sh --change <id>` is an optional read-only
record check. An explicit Workflow-Complete commit runs it on the indexed record;
there is no need to run it manually first. It rejects declared contradictions,
not inadequate evidence it cannot understand. Verification may describe real
browser, review or provider outcomes in ordinary prose; do not invent shell exit
codes for them. Actual commands should retain their observed exit codes where
useful. Failed, pending or missing required CI/runtime/review stays incomplete.
No proposal/design/verification/report/status/registry bundle is required.
Final Git validation separately checks index content, ownership and commit intent.

## Commissioned security audits

Use the [Cloudflare security audit guidance](https://github.com/cloudflare/security-audit-skill/blob/c1c8a8c1471069fb0e188eeaff69b8e8db6564a8/skills/security-audit/SKILL.md)
for a separately requested review of a concrete security boundary. Start with the
project owner, repository and exact source revisions, the question, the files
and environments in scope, the time budget and the stop condition. For a broad
audit, cover the declared areas and state which areas remain open. Use past
results to identify gaps and recheck changed evidence. Check newly published
dependency advisories with a separate current advisory source.

Review read-only source and existing evidence by default. Any execution of
target code requires a suitable isolated environment, synthetic inputs and
separate scope. Have a second reviewer check material findings against the
relevant source. Return the affected boundary, evidence, practical impact,
smallest correction and any remaining uncertainty. The project owner and user
decide what enters development. Keep a compact result and the evidence links
in the existing owning record.

Ordinary save hooks run cheap staged source/safety checks. Completion commits
validate the committed record through the same single engine. Never bypass hooks
or change hook paths to evade a gate. The Claude Bash bypass guard remains active;
per-edit scaffolding and agent-role telemetry are removed.
The commit hook requests completion only for `Workflow-Complete` and preservation
only for `Workflow-Checkpoint`; it never derives either from checked boxes or
unrelated record edits. Explicit intent still validates the actual indexed record.

Archive only if useful and after verified completion; it is optional historical
organization, not another acceptance stage. Use existing filesystem/Git or the
OpenSpec CLI only if it supports this single-record format without manufacturing
old mandatory files. Never rerun completed tests merely to archive or format history.
