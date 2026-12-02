# Model Routing for Formal Plans

Load this only when a formal plan is requested or justified by `AGENTS.md`. Routine localized work does not need model analysis.

## Identify the current route

- When proposing a switch or when routing metadata is requested, state `Runtime: <provider> / <model> / <reasoning or profile>` from system or host metadata. Use `unknown` for any field the runtime does not expose; never infer identity from writing style, filenames, or memory. (If the current model is suitable and no switch is proposed, omit `Runtime: unknown` boilerplate.)
- Treat the IDE or agent host separately from the model provider. A model running in an IDE does not necessarily belong to that IDE's vendor.
- Use a standing model map in `REPOSITORY.md` when present. Otherwise use capability classes below. Do not invent availability, access, pricing, context limits, or tool support.

## Optimize total work

“Token-optimal” means the lowest expected **total** token use or cost that still meets the phase's quality and risk bar. Include retries, failed attempts, duplicated context (such as coordinator pre-reading before delegating), accumulated conversation bloat, verification, handoff overhead, latency, and required tools—not merely the smallest model or cheapest input rate.

Tag every phase or deliverable with one short route and reason. Combine adjacent phases that use the same route. Prefer fresh sessions or isolated workers over appending unrelated phases to a long accumulated conversation where re-reading history outweighs handoff cost.

| Work shape | Default route |
|---|---|
| Search, inventory, formatting, mechanical edits, deterministic checks | Fast/light model; low reasoning |
| Localized implementation and ordinary debugging | Balanced coding model; low or medium reasoning |
| Ambiguous architecture, cross-system failures, hard algorithms, security, migrations, or high-cost review | Frontier coding/reasoning model; increase reasoning only when risk justifies it |
| Image, audio, browser/GUI, long-context, or other specialized work | Capable specialist with the required modality/tools |
| Small remaining work with substantial accumulated context | Keep the current capable model when switching would cost more than it saves |

Exact model names change. Recommend a named model only when the host exposes it or a current, authoritative catalog establishes it. Otherwise recommend a capability class and say what must be available.

## Switch gate

Request a switch when a known available alternative is **materially** better for the next affected phase: it is likely to reduce total usage meaningfully, avoid likely retries, supply a required capability, or improve reliability where failure cost is high. A speculative or marginal advantage is not enough.

When a switch is warranted:

1. Finish the concise plan and identify the earliest affected phase.
2. State `Switch requested: <provider/model or capability class> — <one-sentence reason>`.
3. Pause before executing that phase and ask the developer to switch models, then resume from the named phase.

If the current model is suitable, say so once and proceed without asking. If identity or alternatives are unknown, recommend a capability class; ask only when the uncertainty could materially change quality or cost. If the developer declines or no switch is available, record that decision once and continue when authorized—do not ask repeatedly.

Agents may autonomously use configured runtime, subagent, MCP, or CLI delegation tools—including multi-pool routers and zero-token deterministic shell/build runners—when delegating reduces total token/quota cost, avoids context bloat, or improves reliability, without pausing for a manual switch prompt. Prefer a multi-pool router when moving work onto another provider's quota or a zero-token shell step, and the host's built-in subagents for same-provider fan-out. Changing the primary interactive session's model or invoking unconfigured external providers still requires host support and developer authorization.

## Keep routing cheap

- Use one short model tag per phase, not a separate essay or repeated comparison.
- When delegating a self-contained phase to a workspace-capable worker, pass bounded scope and exit criteria directly without duplicating file reads on the coordinator.
- Prefer a lower reasoning setting on the same capable model—or a fast delegated worker—before adding a manual human model-switch handoff.
- Reuse standing routes in `REPOSITORY.md`; do not research model catalogs for every plan.
- Verify current vendor documentation only when an exact recommendation is material. Model names, prices, limits, and availability are time-sensitive.
- Put routing in a handoff only when an actual model transition or unresolved route affects the next agent.
