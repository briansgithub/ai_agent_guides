# Optional Model Routing

There is no manual model-switch gate. Use configured subagents, MCP/CLI runners, or deterministic shell tools autonomously whenever they improve speed, reliability, or cost.

- Prefer fast/light workers for search, mechanical edits, and deterministic checks.
- Use stronger coding/reasoning models for complex architecture, cross-system debugging, or security-sensitive changes.
- Do not pause execution to ask for manual primary-session model switches unless a task is genuinely blocked by missing modality or capability.
