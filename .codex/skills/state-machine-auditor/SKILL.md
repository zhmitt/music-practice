---
name: state-machine-auditor
description: Review a named lifecycle for hidden states, invalid transitions, and races. Use for a requested state machine audit or a concrete problem with event ordering, retries, or completion.
---

# State Machine Auditor

Find the transition that explains a concrete problem or establish which
transitions the evidence supports. Use the repository's AGENTS.md and any
existing change record for scope and authority.

1. Choose one lifecycle and one question. Use the observed failure or the
   user's priority to narrow broad requests. Identify the entry point, relevant
   source revision, and where the authoritative state is stored. Read source,
   relevant tests, and existing evidence.
2. Reconstruct the actual transitions. Trace reads and writes across flags,
   status fields, optional values, and the callers that change them. Check the
   guard, result, and durable state for each relevant event. Where it matters,
   follow a retry, duplicate event, interruption, or delayed result through
   the real path. Distinguish durable state from derived displays.
3. For each material finding, give the starting state, event, observed or
   source-supported outcome, and the expected outcome. Cite the relevant code
   or evidence. State what remains uncertain and how it affects the conclusion.
   Distinguish a plausible concern from a demonstrated inconsistency.
4. Recommend the smallest change that prevents the evidenced failure. Consider
   reusing an existing status or fixing a transition guard before introducing a
   new state representation. Include a focused regression check when there is
   a concrete failure to catch. Weigh user impact, maintenance effort, and
   how reliably future agents can identify the current state and next action.
   Base likelihood on evidence and state when it is unknown.

By default the audit is read-only. Apply a fix only when the user's request
also covers implementation. Stop when the selected question is answered or a
specific evidence gap prevents a conclusion. Report the flow, the strongest
findings, and the smallest justified next action in the current task. A small
transition table may help when several events affect the same state.

> Review whether a retried release can repeat an already completed effect
> after the local caller times out. Trace the authoritative result, the state
> written after the timeout, and the guard on the next attempt.
