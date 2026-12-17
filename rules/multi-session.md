---
trigger: model_decision
description: Apply when delegating to subagents or parallel tools, or handing off unfinished multi-session work.
---

# Delegation and handoffs

- **Delegation:** Use configured subagents and CLI tools freely; give them scope and exit criteria, not pre-read context. Isolate parallel writers in separate worktrees or disjoint paths.
- **Handoffs:** For unfinished multi-session work, leave a replace-in-place note (goal, decisions, blockers, next step) in the PR or `HANDOFF.md`; delete it when the work lands.
