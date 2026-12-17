---
name: subagent-driven-development
description: Use when user says "execute epic [id]" or when executing beads epics with parallel subagents in the current session
effort: medium
---

# Subagent-Driven Development

Execute a beads epic by dispatching independent implementation issues in parallel waves, then reviewing each completion before closing it.

**Required background:** Load `superpowers-bd:beads` first. If no beads epic exists, run `plan2beads` first. If the work is a plain markdown plan in a separate session, use `executing-plans` instead.

**Announce:** "I'm using Subagent-Driven Development to execute beads epic [epic-id]."

## Quick Start: Shared Workflow

1. `bd show <epic-id>`; parse children, acceptance criteria, Key Decisions, and completion strategy.
2. Detect platform: `claude-code`, `codex`, or another supported native layer. Store it as `platform` in the checkpoint.
3. If `temp/sdd-checkpoint-{epic_id}.json` exists, restore it and resume from the next wave. Do not re-ask budget tier, platform, or wave cap.
4. Resolve budget tier once (`max-20x`, `max-5x`, or `pro/api`) per `budget-and-wave-cap.md`. Never ask; store it in the checkpoint.
5. Codex only: inherit the active Codex model. Do not auto-select models from plan tier unless Codex exposes a reliable authenticated tier signal; route strength with role-specific `model_reasoning_effort`.
6. Detect context tier. Claude Code: extended if the model ID contains `[1m]` **or** is a 1M-native family (`sonnet-5`, `fable-5`); otherwise standard. Codex: use visible model/context info; if unknown, default to standard. See `budget-and-wave-cap.md` Context Tier and the Fable effort ceiling.
7. Build `platform_agent_plan` once per session and store it in the checkpoint. It must name the native dispatch path for implementers, spec reviewers, code reviewers, aggregators, and epic verifier.
8. Claude Code only: detect Codex cross-model advisory review by looking for `<codex-integration>`. Store `codex_enabled` and `codex_install_path` in the checkpoint. In Codex sessions, omit `codex_install_path` and set `codex_enabled: false` or leave it absent because Codex is the orchestrator.
9. Run `bd ready --exclude-label human` (question beads are never dispatched), filter to this epic's children, and exclude blocked/cross-epic/file-conflicting issues.
10. **Pre-flight requirement-conflict scan:** read each in-scope child issue body (`bd show <id>`) and check for contradictory requirements on a shared surface — two issues specifying incompatible behavior for the same file, API endpoint, data contract, or behavioral rule. This is requirement-level contradiction only; `wave_file_map` handles file-write conflicts separately. Also check each child's steps against the hard stops. See Pre-flight Requirement-Conflict Scan.
11. Select wave cap. Use explicit invocation first; otherwise use the budget/context heuristic in `budget-and-wave-cap.md`.
12. Load `wave-orchestration.md`, create the active-wave flag, then dispatch implementers in parallel for non-conflicting ready issues. Mark each issue `in_progress` before dispatch.
13. Route implementer status: `DONE`/`DONE_WITH_CONCERNS` -> review; `NEEDS_CONTEXT`/`BLOCKED` -> re-dispatch, rule, or escalate asynchronously.
14. Run review pipeline: spec review, code review(s), platform-native aggregation when needed, then fix rounds and gap closure under one 3-round cap (Review Rules).
15. Close passing issues immediately with evidence, post `[WAVE-SUMMARY]`, update checkpoint, and loop back to `bd ready --exclude-label human`.
16. When all implementation tasks are closed, dispatch the platform-native epic verifier; after PASS, run `finishing-a-development-branch`. On FAIL, fix and re-verify; a check that still fails after 3 fix attempts escalates and the run ends PARTIAL (`epic-verifier` Fix Limit). The final report's first line is `SDD-STATUS: COMPLETE|PARTIAL` (`metrics-tracking.md`).

## Claude Code Dispatch Path

1. Use `Agent` with `run_in_background: true` for implementers, spec reviewers, code reviewers, aggregation, simplification, and epic verification. Never give an implementer a `name` (teammate mode breaks resume); address it by agentId.
2. Route implementer/reviewer models with the Claude Code table in `budget-and-wave-cap.md`.
3. For 2+ code reviewers, aggregate with `multi-review-aggregation`.
4. If `codex_enabled: true`, run the Codex cross-model advisory review in parallel with Claude Code code reviewers. This is Claude-only advisory input and must not replace Claude reviewer verdicts.

## Codex Dispatch Path

1. Use `spawn_agent` for implementers and reviewers; use `wait_agent` only when the orchestrator is blocked on a result. Keep each implementer open until its task closes: fix rounds resume it with `followup_task` (`send_input` on multi-agent V1).
2. Route specialist work through Codex native agents when available: `spec_reviewer`, `code_reviewer`, `review_aggregator`, and `epic_verifier`.
3. Inherit the active Codex model and route strength with `model_reasoning_effort` per project policy in `budget-and-wave-cap.md`; do not describe Codex work using Claude Opus/Sonnet/Haiku tiers.
4. Assign explicit file ownership in every implementer prompt, tell workers they are not alone in the codebase, and keep write scopes disjoint within each wave.

## Checkpoint Platform Fields

The checkpoint schema includes these platform fields in addition to wave, budget, and metric fields:

```json
{
  "platform": "codex",
  "codex_model_policy": "inherit_active_model",
  "platform_agent_plan": {
    "implementer": "spawn_agent default worker with issue-owned files",
    "spec_review": "spawn_agent agent=spec_reviewer",
    "code_review": "spawn_agent agent=code_reviewer",
    "review_aggregation": "spawn_agent agent=review_aggregator when N > 1",
    "epic_verification": "spawn_agent agent=epic_verifier"
  },
  "codex_enabled": false
}
```

`codex_enabled` means "Claude Code has an external Codex advisory integration available." It is not a Codex-native review switch.

## Legacy Quick Start Mapping

Older checkpoint or prompt: infer a missing `platform` from the session and rebuild a missing `platform_agent_plan` from the active dispatch path; ignore stale Codex model-routing fields (inherit the active Codex model); a missing `codex_enabled` is detected from `<codex-integration>` in Claude Code and treated as false in Codex (native Codex sessions do not run a separate Codex cross-model advisory review).

## Platform Mapping

- **Progress tracking:** map `TaskCreate`/`TaskUpdate` blocks to the native progress tracker. Beads remains the durable source of truth for issue state.
- **Questions:** do not ask mid-epic; `AskUserQuestion` (Claude Code) and `request_user_input` (Codex) are absent in `claude -p` and `codex exec`. Rule or escalate per `rulings-and-escalation.md`.

## Budget Summary

Budget tier selects implementer/reviewer strength and the code-review N for standard/complex issues; simple issues get N=1 (`budget-and-wave-cap.md` Review Fan-Out by Complexity). Exact model routing is platform-specific:

**Claude Code policy**

| Tier | Implementer cap | Spec reviewer | Code reviews (N) | Verifier | Simplify |
|------|-----------------|---------------|--------------|----------|----------|
| max-20x | opus | sonnet for complex | 3 | opus | yes |
| max-5x | opus | sonnet for complex | 3 | opus | yes |
| pro/api | sonnet | haiku | 1 | sonnet | no |

**Codex project policy**

| Tier | Implementer effort | Spec reviewer | Code reviews (N) | Aggregator | Verifier | Simplify |
|------|--------------------|---------------|--------------|------------|----------|----------|
| max-20x | inherit the active Codex model with `model_reasoning_effort=high` | `spec_reviewer` (`high`) | 3 x `code_reviewer` (`high`) | `review_aggregator` (`medium`) | `epic_verifier` (`high`) | yes |
| max-5x | inherit the active Codex model with `model_reasoning_effort=high` | `spec_reviewer` (`high`) | 3 x `code_reviewer` (`high`) | `review_aggregator` (`medium`) | `epic_verifier` (`high`) | yes |
| pro/api | inherit the active Codex model with `model_reasoning_effort=medium` or `high` for complex | `spec_reviewer` (`high`) | 1 x `code_reviewer` (`high`) | skip | `epic_verifier` (`high`) | no |

The Codex table is this repository's effort policy from the current Codex agent layer, not an external guarantee about model availability. On the Claude Code path, the Fable effort ceiling in `budget-and-wave-cap.md` (Model and Effort Policy) still applies: never escalate above `high` (to `xhigh`/`max`) when the active model is Fable.

Default issue complexity is `standard`. Use `complexity:simple|standard|complex` labels when present. Full formulas and edge cases: `budget-and-wave-cap.md`.

## State Machine

```
INIT -> LOADING -> DISPATCH -> MONITOR -> STATUS_ROUTE
STATUS_ROUTE [DONE|DONE_WITH_CONCERNS] -> REVIEW -> CLOSE -> LOADING
REVIEW [Critical/Important] -> FIX_ROUND(R) -> RE_REVIEW -> CLOSE | FIX_ROUND(R+1) | ADJUDICATE (after R3)
STATUS_ROUTE [NEEDS_CONTEXT|BLOCKED] -> RE_DISPATCH -> MONITOR
RE_DISPATCH [3rd NEEDS_CONTEXT] -> ESCALATE (question bead, async) -> LOADING
LOADING [no open implementation tasks] -> EPIC_VERIFIER
EPIC_VERIFIER [PASS] -> COMPLETE
EPIC_VERIFIER [FAIL] -> FIX -> EPIC_VERIFIER | ESCALATE (same check fails after 3 attempts) -> end PARTIAL
```

## Pre-flight Requirement-Conflict Scan

Before dispatching wave 1, read every in-scope child issue body (`bd show <id>` for each). Scan for **contradictory requirements on a shared surface**: two issues specifying incompatible behavior for the same file, API endpoint, data contract, or behavioral rule.

**Distinct from file-conflict detection.** `wave_file_map` detects write-write conflicts at the file level; this scan checks for semantic incompatibilities in the requirements themselves — e.g., issue A requires an endpoint to return 404 on missing keys while issue B requires it to return an empty list.

**Guard, then rule, record, continue.** First check each child's steps against the hard stops; strip a matching step from the implementer's scope and escalate it as its own `human` bead (`rulings-and-escalation.md` Dispatch-Time Guard). Then rule on each contradiction (never by picking an option that deletes data or touches remote state), post `[RULING]`s, carry them into dispatch prompts, and post one epic comment listing surfaces checked and rulings made (a clean scan posts nothing).

## Implementer Status Routing

**DONE:** Start spec review, then code review pipeline.

**DONE_WITH_CONCERNS:** Forward correctness/scope concerns to the spec reviewer. Note observational concerns in the wave summary.

**NEEDS_CONTEXT:** Re-dispatch same issue with missing context. If this happens more than twice, escalate it asynchronously and continue.

**BLOCKED:** More context, a stronger model, a task split, or a ruling on the plan defect; scope changes escalate asynchronously (`failure-recovery.md`). Never ignore a blocker.

## Review Rules

Spec review happens before code quality review. The spec reviewer is skeptical: they must verify against code and requirements, not trust the implementer's report.

Code review N comes from `budget-and-wave-cap.md` (tier N for standard/complex, 1 for simple); micro-task batching is in `dispatch-and-conflict.md`. 2+ reviewers are aggregated: `multi-review-aggregation` (Claude Code), `review_aggregator` (Codex). The Claude-only Codex advisory review runs whenever `codex_enabled: true` on a tier that includes it, whatever N is (even N=1); native Codex sessions skip it (Codex is the orchestrator).

**Fix rounds** (`background-execution.md` Fix Rounds; one cap, 3 rounds, shared with gap closure). Only Critical/Important consensus findings enter the loop; Minor ones go in the close reason. Send the fix as soon as findings exist: the subagent cache goes cold after about 5 minutes. A failing micro-task batch splits instead (`dispatch-and-conflict.md`).
- **R1-R2:** resume the original implementer (Claude Code: `SendMessage` to its agentId, loaded first via `ToolSearch` `select:SendMessage`, since a validation error means load and retry, not fall back; Codex: `followup_task`, or `send_input` on V1). If it can't be messaged, dispatch fresh with the issue id, `[IMPL-REPORT]` and findings; that is the same round, not an extra one.
- **R3:** fresh dispatch one tier up (Codex: one effort step up). After each round, one scoped re-reviewer checks the findings in `fix_base_sha..HEAD` (`re-review-prompt.md`).
- **After R3:** adjudicate with rulings (`failure-recovery.md`); never pause the epic. A finding disputed on spec grounds goes to a ruling at once and does not use a round.

**CANNOT_VERIFY resolution.** A spec reviewer returns `VERDICT: CANNOT_VERIFY` when a finding depends on code or state OUTSIDE the reviewed diff (e.g. a symbol or file owned by a sibling task in a parallel wave). This is neither PASS nor FAIL — the orchestrator must resolve it, and a task may NOT close on an unresolved CANNOT_VERIFY. Take the sibling dependency the reviewer named and check it against `wave_file_map` and the sibling's receipts/`[IMPL-REPORT]`:
- If a closed sibling already satisfies the dependency (the named file/symbol exists and is correct), resolve to PASS and proceed to close.
- Otherwise, HOLD the task (do not close) and re-review it after the sibling lands. If the sibling waits on a question bead, block the held task on that bead too.

## Rulings, Not Stalls

Non-destructive ambiguity gets a recorded `[RULING]` and work continues. Only the hard stops in `rulings-and-escalation.md` wait for a human, asynchronously via a separate `human`-labeled question bead; "every path is a guess" applies only when you can name the options and no source favors any. Security defects are never ruled "keep". A run with any open child ends `SDD-STATUS: PARTIAL` and skips the verifier and finishing.

## Guardrails

**Never:** dispatch blocked issues, cross-epic issues, or file-conflicting issues in the same wave; skip `bd update --status=in_progress`; close without review evidence; start code review before spec review passes; skip Claude-only Codex advisory review when `platform: "claude-code"` and `codex_enabled: true` in the checkpoint.

**Always:** check `bd ready --exclude-label human` before each wave; compare file lists for conflicts; close passing issues immediately; re-check `bd ready --exclude-label human` after each close; write checkpoint after each wave; post `[WAVE-SUMMARY]`.

**Review re-dispatch:** When dispatching the re-reviewer (`Agent`/`spawn_agent`) or writing a fix message, give only the diff, requirements and findings. Route your own assessment ("this is minor", "the plan already chose this", "don't flag X") to the resolution step, never into the reviewer's prompt — it biases an independent review.

**Deadlock:** `bd ready` empty but open issues remain -> if all wait on question beads, end `SDD-STATUS: PARTIAL`; otherwise inspect `bd blocked` for circular dependencies or forgotten closes.

**Crash/compact recovery:** read `temp/sdd-checkpoint-{epic_id}.json`, restore wave state, and resume at LOADING. At COMPLETE, delete checkpoint and metrics files.

## Prompt Templates

- `implementer-prompt.md`: implementation worker contract, self-read pattern, report format
- `spec-reviewer-prompt.md`: skeptical requirements compliance review
- `code-quality-reviewer-prompt.md`: code quality review
- `re-review-prompt.md`: scoped single re-reviewer for fix rounds
- `skills/epic-verifier/verifier-prompt.md`: final epic verification
- `simplifier-dispatch-guidance.md`: post-wave simplification when enabled

## Companion Files

- `budget-and-wave-cap.md`: model matrix, context-tier wave cap formulas, edge cases
- `checkpoint-recovery.md`: checkpoint schema, recovery logic
- `background-execution.md`: event-driven dispatch and platform-native review presentation
- `dispatch-and-conflict.md`: file conflict algorithm and dispatch routing
- `verification-and-evidence.md`: gap closure loop and evidence extraction
- `metrics-tracking.md`: summary templates and usage tracking
- `context-loading.md`: self-read pattern and orchestrator responsibilities
- `failure-recovery.md`: timeout, rejection loop, deadlock, bd errors
- `rulings-and-escalation.md`: hard stops, `[RULING]` and `[HUMAN-NEEDED]` formats
- `wave-orchestration.md`: required before DISPATCH; owns active-wave flag creation, cleanup, and checkpoint ordering
- `example-workflow.md`: complete worked example
