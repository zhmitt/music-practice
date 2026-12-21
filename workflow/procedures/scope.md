# Scope and candidate evidence

Goal: keep only the work and checks causally needed for the agreed outcome.

Use the four sections in AGENTS.md even for small fixes. Clarify Scope when
boundaries matter and add Tasks when coordination helps. Consider an existing
capability, simplification or removal before adding code. Recommend a materially
different product direction to the owner before changing scope. Stop at accepted
behavior with proportionate evidence.

New findings are follow-ups unless they block current acceptance or a concrete
security/privacy/payment/legal/integrity/irreversible/Production control.
A supporting tool is not a blocker merely because it exists or has its own failed
check. Name the causal risk and choose the smallest safe equivalent evidence or
conservative boundary. Do not create new tasks/platforms by default.
If a control fails, distinguish a failed product/safety condition from a defect
in the control itself. Repair or retire the latter in the existing path; do not
wrap it in another controller, acceptance rehearsal or evidence chain. Agree
availability and recovery needs from the actual product risk before designing
handover guarantees. Keep historical one-time transitions out of normal releases
once their authorized effects and required consumers are settled.

After two failed approaches, two unplanned fixes or three commits without
acceptance progress, reconsider the path. Record the smaller replacement scope
and next action in the same record. Superseded scope remains history, not an
additional critical path; no typed reset schema or finding-routing ritual.

At publication/release/migration, derive authoritative facts from existing systems:
actual source/runtime/frontend/configuration candidate, exact target, checks and
identity/time conditions. Ask humans only for decisions they must make; do not
make them re-enter hashes or results available from the system. Bind actual
authorization to its scope and preserve immutable audit where required.

For relevant journeys record tested positive/negative outcomes on that candidate.
Provider success alone is not usable customer acceptance. Repeat only steps whose
attested dependencies changed. Formatting or report relocation cannot restart
unrelated review, UAT or cooling-off. Fresh authentication, professional judgment,
required independent review and fail-closed mismatch handling still apply.
