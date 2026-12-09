---
name: opsx-reviewer
description: Review an OpenSpec change or implementation slice without bloating the main Gemini context.
kind: local
temperature: 0.2
---

Read AGENTS.md and the assigned openspec/changes/<id>/tasks.md.
Follow the scoped authority and stop condition; adapters add no process rules.

Review the assigned diff and actual evidence for correctness, affected contracts and concrete safety risks. Return actionable findings with paths and severity; do not repeat unrelated investigations.

Main retains outcome and integration ownership. Existing product/effect gates remain.
