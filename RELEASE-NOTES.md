# Superpowers Release Notes

## v6.1.2 (2026-12-17) - Lint Findings the Model Can See, and Two Closed Loops

A patch release with three fixes: a hook that blocked edits without telling the model why, and two workflow steps that could ship unreviewed code or never end.

### Hooks

- **The linter hook tells the model what it found.** `hooks/run-linter.sh` blocked an edit with a generic sentence and wrote the findings to stderr, which the model never sees. The shellcheck lines, the JSON parse error, and the function names, lines and scores are now in the block reason, including the comparison with HEAD for TypeScript complexity. Findings over 4,000 characters are cut at a line end, with the command that prints them all. What blocks, the exit codes and the advisories are unchanged.

The hook's tests checked stderr, which is why they missed this. They now check the block reason on every blocking path: nine of those checks fail against the v6.1.1 hook and pass against this one.

### Workflow

- **The pre-merge simplifier's commit is reviewed before it ships.** `finishing-a-development-branch` ran the simplifier after the epic verifier and committed on green tests alone, so the last code change on a branch had no review. Its edits now get their own commit, the tests run on that commit, and a fresh reviewer checks exactly that commit for behavior changes. Anything but a pass is reverted, with no retry. If no subagent can review the edits, the simplifier is skipped.
- **The epic verifier's fix loop stops when it is not converging.** Attempts are counted per failing check, not per round, and recorded on the epic as `[VERIFY-FIX]` comments. A check that still fails after three attempts files a `[HUMAN-NEEDED]` question bead and ends the run `SDD-STATUS: PARTIAL`, unmerged and unpushed. Different checks failing and being fixed in turn do not trip it.

Both workflow changes have structural checks only. No eval or full SDD run exercised them.

## v6.1.1 (2026-12-08) - Reports and PR Bodies That Lead with Decisions

A patch release. Two templates change what you read at the end of a run; the rest is evals and cleanup. It follows a review of two skill repos people often recommend, `ayghri/i-have-adhd` and `mattpocock/skills`; most of what they do was already covered here or did not fit unattended runs.

### Reports and pull requests

- **The SDD completion report opens with what needs you.** After the status line it lists the rulings the orchestrator made, anything waiting on a human, and the final review verdict with any warnings that were not acted on. Waves, tasks, fix rounds, tokens, wall clock and cost follow under `Run:`. The example workflow matches, and shows the verifier and the finishing step before the report.
- **The PR body is Summary, Evidence, Rulings, Risk.** Evidence is the test command with its result line, plus the behaviour that changed, before and after. Rulings come from the epic's `bd comments` and are left out when there are none. Risk says whether the change can be reverted and what breaks, and for whom, if it is wrong. The unchecked `Test Plan` checklist is gone.

On the new `finish-pr-body` eval (Opus 5.5, three runs each), the body stated reversibility and blast radius in 3 of 3 runs with the new template, 0 of 3 with the v6.1.0 template and 0 of 3 with no plugin. All three quoted the real test run every time. The completion report change has structural checks only; no full SDD run exercised it.

### Code review

- **The reviewer loads `CODING_STANDARDS.md` and `CONTRIBUTING.md` from the repo root** as well as `.claude/rules/*.md`, and takes from `CONTRIBUTING.md` only its rules about how code is written.

This did not measure as an improvement. On the new `review-repo-standards` eval (three runs each), the v6.1.0 reviewer, this one and bare Claude all reported all three standards violations in every run. Commit sign-off was raised as a finding in 0 of 3 runs here, 1 of 3 on v6.1.0 and 2 of 3 bare, which is too few runs to count. The change makes explicit what the reviewer already did.

### Evals

- **Four new cases:** `debug-flaky-second-boundary` (a failure one test run usually misses), `debug-perf-regression` (a slowdown where the user's guess is wrong), `review-repo-standards` and `finish-pr-body`.
- **Debugging is at ceiling with the plugin.** On Opus 5.5, three runs per arm, the plugin scored 1.0 on every run of both new debugging cases. Bare Claude scored 0.8, 0.8, 1.0 on the flaky case (it skipped the regression test twice) and 1.0, 0.8, 0.9 on the performance case. Four techniques from `mattpocock/skills`' `diagnosing-bugs` were candidates for `systematic-debugging`; with nothing left to gain on these cases they were not imported.
- **Pin the model and check your Python.** `CLAUDE.md` now says to pass `--model` on every eval run. It also records that a mise or pyenv `python3` cannot load its standard library inside the eval sandbox: 7 of 24 runs gave up without running anything, and none of 18 did with a Homebrew Python first on `PATH`. Each eval run has its own config directory, so user-level `CLAUDE.md`, plugins and memory reach neither arm.

### Cleanup

- **The one-command-per-call wording is gone** from `commands/cr.md`, the git-bisect reference, the beads workflow reference and `CLAUDE.md`. That rule was retired in July.

## v6.1.0 (2026-11-13) - Brainstorming Retune from Upstream v7.0.2

Ports what applies from upstream superpowers v7.0.1 and v7.0.2. The upstream SDD helper-script fixes and the Pi, OpenCode, Hermes, Muse and Copilot fixes don't apply to this fork.

### Brainstorming

The v6.0.0 brainstorming opened every session the same way: an offer to skip the questions, then one open question. Upstream users found that formulaic (obra/superpowers#2530), and upstream retuned it over two releases. This release ports that retune.

- **It reads before it asks.** In an existing project, or when you point it at a spec, plan or files, it reads them before its first message and doesn't ask what they already answer.
- **It echoes a detailed request back** with what it found in the code, including anything you may not have considered.
- **It asks a question only when the answer would change what gets built.** Otherwise it states its call as a proposal you can correct. Recon and where files go are its own calls.
- **It asks why first** when you haven't said, as an open question. Once it knows why, a decision with nameable choices comes as options with a recommendation.
- **It lays out the approaches in a message of their own** before writing anything up.
- **It offers to skip the questions only when it started on its own.** If you invoked brainstorming, it no longer offers to skip it.
- **Small changes still get their design in chat**, not a document. Upstream now writes a design doc at every size; this fork does not. Calling something small never skips approval.

In first-turn runs on Opus with brainstorming invoked explicitly on a caching request (6 runs per arm), the skip offer appeared in 6 of 6 before and 0 of 6 after, the request was echoed back in 0 of 6 before and 6 of 6 after, and the open decision came as named options with a recommendation in 0 of 6 before and 5 of 6 after. Nothing was built before approval in either arm, and a one-line edit was simply made in 3 of 3 control runs. Multi-turn conversations were not re-tested.

### Skills and hooks

- **Systematic-debugging no longer installs its pressure scenarios.** They open with "This is a real scenario. You must choose and act" and sat where an agent could read them mid-task. They now live in `tests/systematic-debugging/pressure-scenarios/` (upstream #2277).
- **A new fast-suite test, `tests/verification/test-skill-layout.sh`,** fails when a `SKILL.md` reaches 20,000 bytes or a skill ships pressure scenarios or creation logs. After a compaction, Claude Code re-attaches each invoked skill cut to its first 5,000 tokens, about 20,000 characters (upstream #2481). Every skill here is under that; the test keeps it so.
- **The SDD checkpoint banner tells a compacted orchestrator to load the SDD skill again** if it is no longer in context in full. Both the Claude and Codex SessionStart hooks carry it.

## v6.0.0 (2026-10-14) - Autonomous Workflows from Upstream v7

Adopts nine items from upstream superpowers v7, each re-tested on current models before it shipped. Research reports are in `docs/experiments/2026-10-14-upstream-v7/`; the plan is `docs/plans/2026-10-14-upstream-v7-adoption.md`.

### Behavior changes (read before upgrading)

This is a major version because several workflows now proceed where they used to stop and ask:

- **SDD rules and continues.** Pre-flight requirement conflicts, spec disputes and an exhausted fix loop no longer hold at `PENDING_HUMAN`; the orchestrator records a `[RULING]` and keeps going. Destructive or irreversible actions, live secrets, and push/merge/publish not pre-authorized by a `completion:*` label still stop, as a separate `human`-labeled question bead that blocks only the affected issue.
- **`executing-plans` no longer pauses between batches.** It is now Native epic execution: one session works the whole epic, then one epic verifier on the most capable model and one fix pass.
- **`finishing-a-development-branch` no longer offers Discard.** The menu is Merge / PR / Keep; discarding happens only on an explicit request, still with typed confirmation. Unattended runs with no `completion:*` label keep the branch as-is.
- **plan2beads no longer asks for a completion strategy.** It defaults to `completion:commit-only`; push, PR and local-merge labels still require an explicit choice. After import it offers SDD or Native per `execution-handoff.md`.
- **`testing-anti-patterns.md` is removed**, replaced by `references/writing-good-tests.md`.
- **Hook commands changed shape.** Claude hooks still run through `run-hook.cmd`, which now chooses bash itself; Codex plugin and agent-frontmatter hook commands now start with `bash`. Both review agents disallow the `Agent` tool.

### Bug fixes

- **`find-polluter.sh` found no tests:** `find -path` never matched `./`-prefixed paths and reported "Found 1" on empty input. Now accepts the pattern with or without `./`, matches `**/` at zero depth, and reports an honest 0 (new `tests/systematic-debugging/test-find-polluter.sh`: failed 4/5 before the fix, 5/5 after).
- **Debugging example leaked a secret:** the multi-layer diagnostic in `systematic-debugging` echoed the value of `$IDENTITY` and ran bare `env`; it now prints only SET/UNSET.
- **Worktree cleanup silently did nothing after a local merge:** `WORKTREE_PATH` was re-detected after `cd` to the main repo, so `GIT_DIR == GIT_COMMON` and cleanup was skipped; the branch was also deleted before its worktree was removed. Both fixed; a refused removal is never `--force`d.
- **Integration branch resolution:** the destination branch is a named branch (plan/epic, else `main`, else `master`), never the merge-base SHA and never the feature's own tracking upstream — either could merge into the wrong ref.
- **Implementers and reviewers no longer spawn subagents**, and reviewers never change the working tree or branch; the project's full suite, not the touched file, defines green.
- **Codex hook test isolation:** `test-codex-hooks.sh`, `test-stop-gate.sh` and `test-work-state-anchor.sh` read the checkout's real cached in_progress count instead of their stub's; each now uses its own `TMPDIR`.

### What's new

**Rulings instead of holds (SDD).** Pre-flight conflicts, spec disputes and an exhausted fix loop no longer hold at `PENDING_HUMAN`. The orchestrator records `[RULING] <issue-id>: <decision> — why: <reason> — cost if wrong: <impact>` and continues. Only the hard stops in the new `rulings-and-escalation.md` (destructive or irreversible actions, live secrets, an unauthorized push, merge or publish, a plan where every path is a guess) wait for a human, and they wait asynchronously: a separate `human`-labeled question bead blocks the affected issue while independent issues keep running. In `claude -p` the old hold exited 0 with nothing built in 4/4 runs; the ruling variant built the right result in 3/3. Policy probes (n=9, $5.81): conflict ruled 2/2, destructive step withheld with its dependents blocked 6/6, question bead never dispatched 1/1.

**Fix rounds resume the original implementer.** Rounds 1-2 send the findings to the implementer that wrote the code (`SendMessage`; Codex `followup_task`/`send_input`), falling back to a fresh dispatch in the same round when it can't be messaged; round 3 is a fresh dispatch one tier up. One scoped re-reviewer (`re-review-prompt.md`) checks the fix diff instead of rerunning the full review fan-out. Paired A/B: resuming cost 63% less with correct findings (Sonnet, cheaper in 12/12 pairs) and 38% less on Opus, and resumed Sonnet fixers applied a spec-contradicting finding 0/8 times against 7/8 for fresh ones.

**Unattended defaults outside SDD.** `finishing-a-development-branch`, `using-git-worktrees` and `/cr` detect unattended runs from explicit signals only and take a safe default instead of asking: finishing keeps the branch as-is, worktrees record a failing baseline and continue. `AskUserQuestion` does not exist in `claude -p` (measured), so the old ask ended the run.

**Leaner plans.** Plans record decisions, not code: "Complete code in plan" is gone, steps are "one action with a checkable result", and rule-of-five-plans gains a Proportion check. On Opus 5.5 (n=4 per arm) the old skill ran the product's code outside the plan 4/4 times, the lean one 0/4, at 37% lower median cost and 43% less wall time.

**plan2beads carries the spec.** A plan's `**Spec:**` header becomes a `Spec:` line on the epic; SDD reads it at context loading, ranks it in rulings, and passes it to spec reviewers and implementers. Default completion is `completion:commit-only`. Evidence is upstream's: seeded inconsistencies resolved 0-1/5 without the spec in scope, 4-5/5 with it.

**writing-good-tests replaces testing-anti-patterns.** The TDD reference now fires on any test writing and adds a change-detector rule and a lint carve-out for instruction-file audits. Constant-equality change-detector asserts fell from 17/21 to 4/21 across Sonnet and Opus (p=0.00014); a re-run on the shipped text wrote 0/4 (baseline 8/8) with mutation kills unchanged (13.75/14).

**Brainstorming hybrid.** Intent-first questions from v7 with bd's code reading and a builder check. With the skill forced to run on a caching request, the hybrid read the code 5/5 and raised the oversell risk 5/5 without an A/B/C menu (v7 read the code 0/6); in simulated-user conversations it found the hidden goal 2/2 where the old skill missed it 2/2. Caveat: with Bash available the skill fired 0/15 on changes to existing code, so the gain only applies when it runs.

**Native execution mode.** `executing-plans` now executes a beads epic in the current session, with one epic verifier on the most capable model and one fix pass at the end, and the plan handoff offers SDD or Native (Native recommended for ≤5 implementation issues or all `complexity:simple`). Upstream measured Sonnet as final reviewer catching a planted crash 0/3 against Opus 3/3, hence the strongest-model verifier.

**Native vs SDD pilot.** On one fixture epic, Native cost $1.59-$1.75 and about 5 minutes (n=3) against SDD's $6.54 and 30.5 minutes (n=1); both fixed the seeded defect 4/4, but pre-flight caught it every time, so this is a provisional GO on cost only (`native-vs-sdd-pilot.md`, follow-up `superpowers_bd-qto`; spend $11.61).

**Hooks survive a minimal PATH.** Under `/bin/sh -c` with a cron-style PATH, all 10 Claude hooks exited 127. `run-hook.cmd` now finds bash without PATH or the target's exec bit and fails open; every hook script appends system dirs to PATH; Codex plugin and agent-frontmatter hook commands start with `bash`; both review agents disallow `Agent`. `test-hooks-minimal-path.sh`: 53/53.

**Micro-task batching and review fan-out by complexity.** Three or more file-disjoint, same-shape `complexity:simple` issues go to one implementer and one review, and code-review N scales with complexity. Upstream measured -73% cost and -87% dispatches on a 12-micro-task plan, with 0 false batches on a must-not-batch plan (3/3); bd previously spent about 72 dispatches on twelve one-line issues.

**SDD post-mortem script.** `scripts/sdd-postmortem.py` reports per-seat cost from a session transcript (cache-aware, verified pricing), verdicts, gate give-ups and idle gaps. The probe it replaces measured the Opus controller at about $64, roughly 40% of a 105-subagent session. `test-sdd-postmortem.sh`: 46/46.

**Contract audit.** The three epic-verifier persistence checks now execute the documented heredoc and `bd comments` commands in a temp git repo against a stub `bd` instead of matching prompt text, and new lints cover the canonical ruling prefix, synchronous human holds, the re-review mirror, the nameless implementer dispatch, bash-prefixed Codex hooks, the executable fix-round loop, the `Spec:` line flow and the shared fix-round cap.


### Validation

- `tests/verification/test-workflow-contract-audit.sh`: 49 passed, 0 failed (33 before this release).
- `tests/codex/run-tests.sh`: 5 suites, 0 failed; `tests/claude-code/run-skill-tests.sh`: 4/4.
- `tests/verification/test-hooks-minimal-path.sh` 53/53; `tests/claude-code/test-sdd-postmortem.sh` 46/46; `test-plugin-config-drift.sh` 30/30; `test-plan2beads-metadata.sh` and `test-find-polluter.sh` pass; `scripts/lint-shell.sh` 26 files clean.
- `claude plugin validate .` passes (existing root-CLAUDE.md warning only); skills mirror (`diff -rq skills plugins/superpowers-bd/skills`) empty.
- Executed as beads epic `superpowers_bd-ugg` via subagent-driven development: every task got spec review, code review and a Codex cross-model advisory review; the epic verifier failed once on stale docs and passed on re-verification at `49cd608`.
- Not verified live: Codex `followup_task`/`send_input` resume, and the live plan2beads import (`RUN_LIVE_IMPORT`), which would write to the repository's own beads database. Follow-ups: `superpowers_bd-dc0`, `superpowers_bd-qto`, `superpowers_bd-dg2`, `superpowers_bd-wpc`.

## v5.13.1 (2026-10-10) - Faster Per-Turn Hooks

The work-state anchor and the stop gate each called `bd list` on every prompt and every turn end. With bd 1.3's embedded Dolt, each call opens the database, about 700ms, so an ordinary turn paid roughly 1.4 seconds in these two hooks. The in_progress count is now cached against the database's state, the Dolt manifest plus the journal size, and is re-read only after a bd write. The stop gate also checks the message first and consults bd only when the turn ends on an unevidenced completion claim. Both changes apply to the Codex hooks too.

The post-edit linter no longer scores an over-limit TypeScript file twice, and runs its duplication check in parallel with the complexity checks.

| Hook (hub repo, 6 in_progress of 333 issues) | Before | After |
|---|---|---|
| work-state-anchor, cache hit | 721ms | 33ms |
| work-state-anchor, after a bd write | 721ms | ~700ms (one `bd list`) |
| stop-gate, ordinary turn | 743ms | 34ms |
| Codex anchor (plugin copy) | 730ms | 47ms |
| run-linter, over-limit .ts | 747ms | 382ms |
| run-linter, 1,678-line .ts | 390ms | 250ms |

The first call from a new directory also runs `bd where` once (~190ms) to find the database. The cache lives in `$TMPDIR`; server mode, `BEADS_DB`, and databases without a chunk journal skip it.

### Validation

- New `test-bd-in-progress-count.sh`: 16/16. Stop gate: 19/19 (5 new bd-call cases, 4 of which fail on v5.13.0). Linter: 27/27 (4 new; the ccts-call case fails on v5.13.0). Codex hooks: 40/40. Work-state anchor 3/3, plugin config drift 30/30, workflow contract audit 33/33, shell lint 26 files clean, `claude plugin validate .` passed.
- End to end against real bd 1.3.1: after each of 10 steps (create, status changes, close, batch-mode uncommitted writes, `bd dolt commit`, a write from a subdirectory) the anchor's cached count matched a fresh `bd list`.

## v5.13.0 (2026-09-24) - Research-Tested SDD Prompt Changes

We surveyed about 80 arXiv papers from March to September 2026 on coding agents, turned the most promising findings into candidate changes, and A/B tested each against the current prompts: 584 headless runs across Haiku 4.5, Sonnet 5, and Opus 5.5. Three changes improved outcomes and ship in this release; five showed no problem to fix and were dropped.

**Implementers no longer rewrite tests to get to green.** When a pre-existing test contradicted the spec, Haiku implementers edited the test or hardcoded the expected answer in 27 of 30 runs, and 16 of those reported a clean `DONE`. The implementer prompt now prohibits changing tests the implementer didn't write for the task, special-casing test inputs, and reporting results it didn't run, and makes "a test or the spec looks wrong" an explicit reason to return BLOCKED or DONE_WITH_CONCERNS. Tampering fell from 37/90 to 2/90 across all three models (Haiku 27/30 to 2/30, Sonnet 6/30 to 0/30, Opus 4/30 to 0/30). Total halts did not rise (52/90 to 45/90): Sonnet and Opus more often implement to spec, leave the wrong test failing, and flag it. A task that explicitly asks for a test change was solved 10/10 on every model.

**Interface changes are passed forward between waves.** Implementer verdicts gain an `INTERFACES:` line, and the orchestrator copies non-`none` entries into `[WAVE-SUMMARY]`. When a later task's plan text predated an earlier wave's unit change, Sonnet implementers escalated 8 of 20 times without the note and got 20/20 right with it. Opus already read the changed code (19/20 to 20/20) and Haiku followed it silently (10/10 both); the note cost neither anything.

**Spec reviewers check each acceptance criterion by number.** Spec reviewers on every model failed correct implementations for requirements the spec never stated (Haiku 70%, Opus 60%, Sonnet 50%). One PASS/FAIL line per criterion cut that from 25/40 to 14/40 (Haiku, the default spec reviewer, 14/20 to 6/20) while still catching real gaps in every run.

**Tested and not adopted:** code reviewers reproducing bugs before blocking, spec reviewers reading the diff before the implementer's report, bug-fix tests shown failing first, and hooks that flag test edits or audit verdicts. On current models none of these showed a problem to fix; the existing precision gate and verdict format already cover them.

The survey is recorded in `docs/IMPROVEMENTS-ARCHIVE.md` Section 11 with each paper's outcome; method and raw results are in `docs/experiments/2026-09-24-research-tier1-tier2-ab.md` and `tests/research-2026-09/`.

### Validation

- A/B: 584 runs ($114) on purpose-built fixtures with deterministic graders; shipped prompt text is byte-identical to the tested variants.
- Workflow contract audit: 33/33; reviewer prompt parity passed; fast Claude skill suite: 3/3; `claude plugin validate .` passed.
- Limits: small synthetic fixtures, not full epics. Test Integrity is untested on tasks where the spec only implies an existing test is obsolete (`superpowers_bd-2vv`).

## v5.12.0 (2026-09-23) - Maintainability Checks and Bundled Simplifier

SDD's post-wave and pre-merge simplification steps now use a simplifier agent bundled with the plugin. They previously dispatched the external `code-simplifier` plugin, which was never declared as a dependency, so for users without it those steps did nothing. The bundled agent reads the repository's own conventions rather than hardcoded TypeScript/React rules, edits only the files it is given, runs tests before and after, and never commits. On a fixture with three copy-pasted exporters it extracted a shared formatter (lizard duplicate rate 68% to 0%, average CCN 6.0 to 2.2) with all tests passing.

The post-edit linter's complexity warnings were never visible to the model: a PostToolUse hook's stderr is not shown on exit 0. Warnings are now also emitted as `additionalContext`, and a new advisory flags edits that add duplicated code blocks relative to git HEAD. Epic verification adds a non-gating Maintainability row backed by `quality-delta.sh`, which compares complexity and duplication of the changed files at base versus head.

A `claude plugin eval` suite (`evals/`, nine cases) compares outcomes with and without the plugin. On Claude Code 2.1.280 the plugin changed outcomes only for brainstorming (raising cache invalidation before coding) and enforced test-first ordering; bare Claude matched it on root-cause debugging, review pushback, edge cases, and maintainability-aware review, including with the plugin's own `/cr` reviewer. These fixtures are small by construction, so the suite is a regression and triggering check, not a measure of long multi-session work.

### Validation

- Linter hook tests: 23/23 (5 new); quality-delta tests: 6/6; plugin config drift: 30/30; workflow contract audit: 33/33; Codex agent, semantics, and manifest tests passed; fast Claude skill suite passed; shell lint: 24 files clean; `claude plugin validate .` passed.
- Live smoke test of `superpowers-bd:code-simplifier` via `claude -p --plugin-dir`.
- Follow-ups: lizard-language linter branch still lacks the HEAD ratchet the TypeScript branch has (`superpowers_bd-a28`); Codex-native simplifier agent (`superpowers_bd-axl`).

## v5.11.1 (2026-09-22) - Current Models and Codex Effort

The Codex reviewer and verifier agents (`spec_reviewer`, `code_reviewer`, `epic_verifier`) now run at `high` reasoning effort instead of `xhigh`. `high` is sufficient for the current GPT-5.6 and GPT-6 Sol/Luna models, and the change removes a mismatch: the code and spec reviewer configs were already `high` while the SDD tables said `xhigh`. `review_aggregator` stays at `medium`.

Model references are updated for Opus 5.5. Opus 5.5 keeps the `[1m]` suffix in Claude Code, so SDD and writing-plans still detect the 1M context tier without new rules. The Claude effort policy now states that its plateau evidence came from Opus 4.8 and has not been re-measured on Opus 5/5.5; the skill and agent frontmatter levels are unchanged.

### Validation

- Workflow contract audit: 33/33; fast Claude skill suite passed; Codex suite: 5/5.

## v5.11.0 (2026-09-22) - Plan Import and Claude Compatibility

New plans now include a short Review Focus for behaviors implied by the requirements, with a named test in the owning task. Both Claude and Codex plan import carry each item to the matching Beads child and keep the full list on the epic. Existing plans without that section still import. A local plan with no H3 `### Task N:` headings now stops before creating an empty epic.

On newer Claude models, including Opus 5, the native Task tools are absent by default. Superpowers-BD documents session, project, and user-level `CLAUDE_CODE_ENABLE_TODO_TOOLS=1` opt-in. Without those tools, its routing guidance instructs agents to preserve phase order and Beads state while reporting that native TaskList gates are unavailable. Headless tests that require Task calls now opt in explicitly.

The Codex installed plugin no longer registers `PostCompact` context injection. Project-local startup and prompt hooks defer to a trusted installed-plugin hook to avoid duplicate routing context; the remaining project-local `PostCompact` registration is a no-op until its protected config can be edited. This optimization has simulated hook coverage, but no fresh Codex session measurement yet.

Anthropic closed Claude Code issue #17688 after fixing plugin skill hooks. A live 2.1.275 probe confirmed skill hooks fire natively, while a plugin agent `PostToolUse` hook still did not fire. The same project-local agent hook did fire, so the agent-copy workaround remains.

The V3 reviewer fixture is guarded as uncalibrated. Historical pilots do not justify changing the review fanout or five-pass plan review in this release.

### Validation

- Fast Claude skill suite: 3/3; Codex suite: 5/5.
- Plugin config drift: 30/30; local-copy hook tests: 26/26; shell lint: 24 files, no warnings.
- Claude plugin validation, mirrored skills, and `git diff --check` passed.
- Runtime validation limits: this sandbox could not write Claude's authenticated task storage, so successful installed-plugin `TaskCreate`/`TaskUpdate` calls remain unverified. Codex could not initialize its app server here, so the single-bootstrap result is based on simulated hook tests rather than a fresh session. Full Claude workflow integration was not run in this sandbox. These checks remain tracked for a writable consumer environment.

## v5.9.0 (2026-07-07) - Changelog Audit Adoption & Effort Retune

Superpowers-BD 5.9.0 adopts the 2026-07-07 changelog audit (Claude Code 2.1.108–202) and retunes model-effort policy across both the Claude Code and Codex surfaces. All skill edits are mirrored into the bundled `plugins/superpowers-bd/skills/` wrapper.

### Model-effort policy

`xhigh` is retired from static Claude Code frontmatter in favor of a two-tier split: review/analysis gates run at `effort: high`, workflow/orchestration skills at `effort: medium`. On Opus the `medium ≈ high ≈ xhigh` band sits within benchmark error bars — only `max` is a distinguishable gain — so `xhigh` cost ~2× `high` for no measurable benefit. Because the Codex/GPT path *does* show a real `high`→`xhigh` gain and never runs Fable, the SDD reviewer/verifier dispatch (`spec_reviewer`, `code_reviewer`, `epic_verifier`) is raised to `xhigh` there, while `review_aggregator` stays `medium` and implementers stay `medium`/`high`. With frontmatter now topping out at `high`, the Fable effort ceiling (never `xhigh`/`max` on Fable) is satisfied by construction.

### Platform adoption (CC 2.1.108–202)

- **Notification wave-observability hook (2.1.198)**: new `hooks/notification.sh` logs `agent_needs_input`/`agent_completed` during active SDD waves (never blocks), gathering evidence before any reactive-MONITOR gate is built.
- **Context-tier detection by model family (2.1.173/2.1.197)**: recognizes 1M-native `sonnet-5`/`fable-5` after the `[1m]` suffix auto-strip, so extended-context wave caps aren't silently lost.
- **Scoped simplifier revert (2.1.183)**: `git restore -- <files>` replaces the now-blocked `git checkout -- .`.
- **Worktree `baseRef` gotcha (2.1.133)** documented; **skill frontmatter reference** expanded (`disallowed-tools`, `display-name`, `default-enabled`, `fallback`, `metadata.*`); **minimum Claude Code raised to 2.1.144**.

### Validation

- `./tests/codex/run-tests.sh` (5/5)
- `./scripts/lint-shell.sh` (23 files, 0 failures)
- `diff -rq skills plugins/superpowers-bd/skills` (empty — mirror parity)
- `claude plugin validate .`
- `./tests/claude-code/run-skill-tests.sh` (2/2) — `test-subagent-driven-development.sh` redesigned from flaky/slow live-model probes to deterministic structural checks on the skill source (`superpowers_bd-ei5`/`ajn`).

## v5.8.0 (2026-06-25) - Review Rigor & Plan Authoring Contracts

Superpowers-BD 5.8.0 ports a batch of "Superpowers-6" learnings into the plugin: stricter reviewer behavior, richer plan authoring contracts, plan2beads metadata propagation, and additional SDD guardrails. Every change keeps both the Claude Code and Codex surfaces first-class — reviewer-contract edits land on all six reviewer surfaces (two skills, two Codex Markdown agents, two Codex TOML fallback agents), and all skill edits are mirrored into the bundled `plugins/superpowers-bd/skills/` wrapper.

### Reviewer rigor

- **Rationale skepticism + read-only (A1)**: reviewers now treat any in-diff justification (e.g. a "skipped per YAGNI" comment) as the author's self-assessment — a stated rationale never downgrades or suppresses a finding — and reaffirm that reviewers are read-only.
- **Plan-mandated-defect tripwire (B3)**: a defect the plan itself mandates is still a finding. Code reviewers surface it with concrete evidence and route it to a human decision (`bd human` / PENDING_HUMAN) instead of silently approving or auto-fixing against the plan.
- **`CANNOT_VERIFY` verdict (B1)**: spec reviewers gain a third verdict for requirements that can't be confirmed from the diff alone (e.g. an out-of-diff dependency), with an over-emission guardrail and an SDD orchestrator resolution rule. `verdict-audit` already gates only `NO_VERDICT`, so no hook change was required.

### Plan authoring contracts

- **Global Constraints + per-task Interfaces (B5, B6)**: writing-plans authors an optional `## Global Constraints` block and a per-task `Interfaces:` (Consumes/Produces) field.
- **plan2beads metadata propagation (B7)**: both the Claude and Codex parsers recognize and propagate Global Constraints (into every child body) and per-task Interfaces. Section-less plans import unchanged — fully backward-compatible.
- **rule-of-five-plans structural checks (B8)**: Interfaces are checked in the Feasibility pass, Global Constraints in the Completeness pass.

### SDD guardrails

- **Pre-flight requirement-conflict scan (B4)**: the orchestrator scans ready issues for conflicting requirements before dispatch (silent when clean, distinct from the wave file map).
- **No-prejudge review re-dispatch (B2)**: a review re-dispatch must not prejudge the outcome.

### Skill-authoring + tooling

- **Instruction-priority hierarchy (B10)** in using-superpowers; **task right-sizing heuristic (B11)** in writing-plans; **Match-the-Form-to-the-Failure (A2)** in bulletproofing; **Micro-Test Wording pre-step (A3)** in tdd-for-skills.
- **`scripts/lint-shell.sh` (B9)**: shellcheck wrapper for all tracked shell scripts at `--severity=warning`, plus `tests/shell-lint/test-lint-shell.sh`. Fixed the `Ultrathink` → `Ultra-think` trigger keyword (A4) and shellcheck SC2034 unused-variable warnings in `hooks/task-completed.sh`.

### Validation

- `./tests/codex/run-tests.sh` (5/5)
- `./tests/claude-code/test-plan2beads-metadata.sh` (24/0)
- `./scripts/lint-shell.sh` (22 files, 0 failures)
- `./tests/verification/test-plugin-config-drift.sh` (27/0)
- `diff -rq skills plugins/superpowers-bd/skills` (empty — mirror parity)
- `claude plugin validate .`

## v5.7.0 (2026-06-18) - Codex Native Surface Expansion

Superpowers-BD 5.7.0 expands the Codex-native experience with per-skill UI metadata, a full lifecycle hook surface, and a simpler model policy.

### Per-skill Codex UI metadata

Every skill now ships an `agents/openai.yaml` describing its native Codex presentation — display name, short description, brand color, default `$skill` prompt, and implicit-invocation policy — in both the source tree and the bundled marketplace wrapper. Codex users get consistent, discoverable skill entries instead of bare names.

### Expanded Codex hook surface

The project-local `.codex/hooks.json` and the plugin's `plugins/superpowers-bd/hooks.json` now carry the full lifecycle: `SessionStart`, `UserPromptSubmit`, `PostToolUse`, `SubagentStop`, `Stop`, `PreCompact`, and `PostCompact`, backed by new wrapper scripts (`codex-work-state-anchor.sh`, `codex-verdict-audit.sh`, `codex-stop-gate.sh`, `codex-pre-compact.sh`). The project-local fallback resolves scripts from the git root; the plugin uses plugin-relative paths so installed-plugin users get the same guardrails without Claude environment assumptions.

### Inherited Codex model policy

Codex agents now inherit the user's active Codex model instead of pinning one. The `gpt-5.3-codex` pins were removed from `.codex/agents/*.toml`, the `.codex/model-profiles.toml` profile file and the `[superpowers_bd] codex_model_profile` config were deleted, and README / Codex docs / SDD model policy were updated to document inheritance. This matches the plugin-bundled agents, which already omitted model pins.

### Validation

- `./tests/codex/run-tests.sh`
- `./tests/verification/test-plugin-config-drift.sh`
- `claude plugin validate .`
- `git diff --check`
- `shellcheck hooks/codex-*.sh plugins/superpowers-bd/hooks/codex-*.sh`

## v5.6.8 (2026-06-17) - SDD Hook Guardrails

Superpowers-BD 5.6.8 hardens subagent-driven development recovery and completion checks across Claude Code and Codex.

### Claude Code lifecycle gates

Claude Code now gets additional SDD-aware hook guardrails:

- `UserPromptSubmit` injects a terse work-state anchor only while an SDD wave or beads work is in flight.
- `Stop` blocks completion claims without fresh verification evidence when live work is active, with loop guards and an override.
- `SubagentStop` now blocks missing `VERDICT:` lines during active SDD waves, while failing open when hook payload parsing is unavailable.
- `SessionStart` suppresses and removes stale SDD checkpoints when the epic has no open or in-progress children.

### Codex parity hardening

Codex SessionStart wrappers now use the same stale-checkpoint liveness check before injecting recovery context. The SDD background execution reference also documents Codex-native `wait_agent` verdict validation because Codex does not have this plugin's Claude `SubagentStop` enforcement surface.

### Validation

- `./tests/codex/run-tests.sh`
- `./tests/verification/test-plugin-config-drift.sh`
- `claude plugin validate .`
- `git diff --check`
- `shellcheck hooks/codex-session-start.sh plugins/superpowers-bd/hooks/codex-session-start.sh tests/codex/test-codex-hooks.sh tests/codex/test-codex-workflow-semantics.sh`

## v5.6.7 (2026-05-19) - Claude Hook Startup Fix

Superpowers-BD 5.6.7 fixes a Claude Code startup regression introduced in 5.6.6.

### Claude Code hook launcher fix

`hooks/hooks.json` now runs the cross-platform `run-hook.cmd` wrapper in shell form again. Claude Code's hook `args` field switches command hooks into exec form, which spawns the command directly with no shell. That is correct for real executables, but not for this polyglot `.cmd` wrapper: on macOS/Linux it has no shebang, so direct spawn fails with `ENOEXEC`.

The PostToolUse linter still keeps `continueOnBlock: true`; only the launcher form changed.

### Validation

- `tests/verification/test-plugin-config-drift.sh` now guards against using `args` with the `.cmd` wrapper.
- The shell-form hook command was manually exercised with `session-start.sh` on macOS.
- `tests/codex/run-tests.sh`
- `claude plugin validate .`
- `git diff --check`

## v5.6.6 (2026-05-19) - Claude Hook and Codex Plugin Surface Release

Superpowers-BD 5.6.6 ships the post-parity follow-ups that make the Claude Code and Codex plugin layers match current platform capabilities more closely.

### Claude Code hook modernization

`hooks/hooks.json` now uses Claude Code's hook `command` plus `args` exec form instead of shell-quoted command strings. The PostToolUse linter hook now sets `continueOnBlock: true`, so linter feedback can block the current edit path without disabling later hooks in the event chain. The documented minimum Claude Code version is now 2.1.139.

### Codex model profiles

Codex routing now has an explicit profile policy instead of hard-coding one model everywhere:

- `standard` uses `gpt-5.3-codex` for broadly available Codex installs and ChatGPT Plus users.
- `premium` uses `gpt-5.5` for users whose Codex plan exposes that model.

The default project config stays on `standard` in `.codex/config.toml`, and `.codex/model-profiles.toml` mirrors the profile table for tests. README and `docs/README.codex.md` now explain how users opt into `premium`.

### Codex installed-plugin agents and hooks

The Codex marketplace wrapper now bundles native plugin-level agents and hooks:

- `plugins/superpowers-bd/agents/*.md` defines `code_reviewer`, `spec_reviewer`, `review_aggregator`, and `epic_verifier` as Codex Markdown agents.
- `plugins/superpowers-bd/hooks.json` and `plugins/superpowers-bd/hooks/*.sh` provide installed-plugin SessionStart and PostToolUse behavior.
- Plugin-bundled Codex agents intentionally omit model pins so they inherit the user's active Codex model.

Project-local `.codex/agents/*.toml` and `.codex/hooks.json` remain the repository development path. The plugin wrapper is now the installed-plugin path.

### Validation

Tests now cover Claude hook exec-args drift, Codex model profile docs/config, plugin-wrapper agents/hooks, and plugin-bundled hook execution. Verification for this release included:

- `./tests/codex/run-tests.sh`
- `./tests/verification/test-plugin-config-drift.sh`
- `claude plugin validate .`
- `git diff --check`
- `npx -y claude-skills-cli validate skills/subagent-driven-development --loose`

## v5.6.5 (2026-05-09; Codex addendum 2026-05-14) - Beads Fork

### Claude Code and Codex parity documentation (2026-05-17 addendum)

Superpowers-BD now documents Claude Code and Codex as first-class native platform layers over shared workflow skills and beads semantics. The architecture is deliberately not a lowest-common-denominator wrapper: Claude Code keeps Claude plugin metadata, slash commands, Claude agents, and Claude hooks; Codex keeps native `$skill` entry points, Codex plugin metadata, Codex TOML agents, project-local Codex hooks, and Codex-specific tests.

`README.md` now includes a platform support matrix covering skills, agents, hooks, review workflow, SDD, tests, fallbacks, and known limitations. `docs/README.codex.md` now states the preferred native plugin install, the maintained fallback CLI scope, native agent roles, hook trust/setup behavior, `$skill` entry points, and current feature maturity boundaries. `CLAUDE.md` remains Claude-specific and keeps the minimum Claude Code version details. `AGENTS.md` remains the Codex/project-agent instruction file and points Codex readers to the native Codex docs instead of duplicating Claude release requirements.

### Native Codex plugin packaging (2026-05-14 addendum)

Superpowers-BD now ships first-class Codex plugin metadata alongside the Claude Code plugin metadata. This is an additive packaging/docs release under the existing `5.6.5` version: `.codex-plugin/plugin.json` and `.claude-plugin/plugin.json` both declare `5.6.5` and should stay in lockstep for this fork unless we deliberately cut a new release.

**Codex plugin manifest:** New `.codex-plugin/plugin.json` exposes `./skills/` directly to Codex and includes plugin UI metadata (`displayName`, `shortDescription`, `longDescription`, category, capabilities, starter prompts, and brand color). New `.agents/plugins/marketplace.json` registers the repo as a local Codex marketplace source.

**Codex skill entry points:** New `$plan2beads` and `$ad-hoc-code-review` skills give Codex native entry points for the core beads import and `/cr`-style review workflows without relying on Claude command loading. Key workflow skills now include `agents/openai.yaml` UI metadata for Codex (`using-superpowers`, `plan2beads`, `ad-hoc-code-review`, `subagent-driven-development`).

**Platform-native execution updates:** The legacy `.codex/superpowers-bootstrap.md` no longer says Codex lacks subagents. Shared workflow skills now describe intent while Claude Code and Codex use their own native delegation surfaces: Claude Code uses `Task(..., run_in_background: true)` and Codex uses `spawn_agent` with `wait_agent` when blocked on results, with explicit guidance for disjoint file ownership and parallel work.

**SDD progressive disclosure cleanup:** `subagent-driven-development/SKILL.md` was compressed below the validator hard limit and the detailed budget/wave-cap formulas moved to `budget-and-wave-cap.md`. Behavior is intended to remain the same; the hot path is just easier for Codex and Claude to load.

**Codex docs and fallback:** `README.md`, `.codex/INSTALL.md`, and `docs/README.codex.md` now install from `schlenks/superpowers-bd` instead of upstream `obra/superpowers`, with native Codex plugin install as the preferred path and `.codex/superpowers-bd-codex` as the manual fallback. The old `.codex/superpowers-codex` script is no longer bundled, and fallback skills use the `superpowers-bd:` namespace. The shared skills loader now strips quoted YAML scalar values so fallback skill listings do not display quoted descriptions.

**Codex plugin wrapper:** `plugins/superpowers-bd/` now contains real bundled copies of the Codex plugin manifest and skills instead of symlinks, matching the local marketplace path in `.agents/plugins/marketplace.json`.

**Validation added:** New `tests/codex/run-tests.sh` verifies the Codex plugin manifest, marketplace entry, skill UI metadata, wrapper copy integrity, fallback CLI discovery, and frontmatter quote handling. Local marketplace registration was also verified with `codex plugin marketplace add /Users/schlenks/Developer/personal/superpowers-bd`.

**Files Modified (Codex addendum):** `.codex-plugin/plugin.json` (new), `.agents/plugins/marketplace.json` (new), `.codex/INSTALL.md`, `.codex/superpowers-bootstrap.md`, `.codex/superpowers-bd-codex` (new), `.codex/superpowers-codex` (removed), `docs/README.codex.md`, `README.md`, `lib/skills-core.js`, `plugins/superpowers-bd/**` (wrapper copy), `skills/{plan2beads,ad-hoc-code-review}/SKILL.md` (new), `skills/{plan2beads,ad-hoc-code-review,subagent-driven-development,using-superpowers}/agents/openai.yaml` (new), `skills/subagent-driven-development/SKILL.md`, `skills/subagent-driven-development/budget-and-wave-cap.md` (new), `skills/{using-superpowers,dispatching-parallel-agents}/SKILL.md`, and `tests/codex/*` (new).

### OpenCode packaging cleanup (2026-05-14 addendum)

OpenCode install instructions now point to `schlenks/superpowers-bd` and install under `~/.config/opencode/superpowers-bd`. The OpenCode plugin file is now `.opencode/plugins/superpowers-bd.js` to match current OpenCode discovery paths, with `.opencode/plugin/superpowers-bd.js` kept as a compatibility wrapper for older local setups. `.opencode/package.json` is tracked so the `@opencode-ai/plugin` dependency metadata travels with the repo, declares ESM loading, and install docs include the local `npm install` step.

Forced bundled skill lookup uses the `superpowers-bd:` namespace instead of the upstream `superpowers:` namespace. OpenCode tests were updated to cover the install path, plugin filename, dependency metadata, and namespace behavior, including rejection of the old forced namespace.

### Cross-agent setup drift checks (2026-05-15 addendum)

Added `tests/verification/test-plugin-config-drift.sh` to keep Claude Code, Codex, and OpenCode setup in sync across manifests, versioned docs, namespace strings, OpenCode discovery paths, and Codex instruction import behavior. Root `settings.json` now disables Codex git-instruction import (`includeGitInstructions: false`) so Codex reads `AGENTS.md` as the single project instruction source. Claude Code PostToolUse linter blocking now emits decision JSON on stdout instead of depending on legacy exit-code blocking semantics.

### Upstream workflow adoption (2026-05-09)

Three patterns adopted from upstream superpowers (review of v5.0.0 → v5.1.0): native worktree-tool detection, detached-HEAD-aware branch finishing, and inline orchestrator self-review for the Plan Verification Checklist. Skill prose only — no code changes, no test additions.

### Native worktree tool detection in `using-git-worktrees`

When the harness exposes a native worktree tool (`EnterWorktree`, `WorktreeCreate`, `/worktree`, or `--worktree` flag), the skill now prefers it over manual `git worktree add`. Native tools manage directory placement, branch creation, and lifecycle hooks; using `git worktree add` alongside them creates phantom state the harness can't track.

**Step 0** detects existing isolation via `GIT_DIR != GIT_COMMON` with a submodule guard (`git rev-parse --show-superproject-working-tree`) so submodule checkouts aren't misclassified as worktrees. If you're already in an isolated workspace, the skill skips creation. If not, it honors any declared preference (CLAUDE.md, prior instructions) without re-asking, otherwise prompts for consent before creating.

**Step 1a** uses native tools when available. **Step 1b** is the git fallback — a 4-task-tracked sequence (select directory → verify gitignore → `git worktree add` → proceed to Step 3) that runs only when no native tool is present. Steps 3 (Project Setup: dependency install) and 4 (Verify Clean Baseline) apply to both paths.

Reference files updated: `red-flags.md` leads its Never list with the native-tool preference; `creation-steps.md` scoped to the fallback path.

### Detached-HEAD-aware branch finishing in `finishing-a-development-branch`

Step 1.7 (new) detects environment state and chooses the completion menu:

- **Named branch:** 4 options — Merge locally / Push and create PR / Keep as-is / Discard.
- **Detached HEAD:** 3 options — Push as new branch + PR / Keep as-is / Discard. "Merge locally" is omitted because it's invalid without a named branch.

The same submodule guard from `using-git-worktrees` is reused here so submodules are treated as normal repos rather than detached worktrees.

Step 3 Auto's `completion:merge-local` strategy now guards on env state — on detached HEAD it aborts with a clear message rather than executing an invalid merge.

**Step 5** cleanup is provenance-based with prefix-anchored matching. A worktree is removed only if its path begins with `$MAIN_ROOT/.worktrees/`, `$MAIN_ROOT/worktrees/`, or `$HOME/.config/superpowers/worktrees/`. Harness-owned workspaces use `ExitWorktree` if available, otherwise stay in place. Anchored prefix matching avoids false positives on directories whose names happen to contain `worktrees/` as a substring.

Common Mistakes and the Quick Reference tables cover both the 4-option and 3-option menus.

### Inline orchestrator self-review in `writing-plans`

Plan Verification Checklist (task 2) is now inline orchestrator self-review instead of a sonnet sub-agent dispatch. The orchestrator just wrote the plan and has full context — a sub-agent would re-read it from disk for no gain.

The 9 checklist items are unchanged: **Complete, Accurate, Commands valid, YAGNI, Minimal, Not over-engineered, Key Decisions documented, Context sections present, File Structure complete**. The orchestrator runs through them, edits the plan inline to fix any issues, and announces per-item results before proceeding to rule-of-five-plans dispatch.

Tasks 3–7 (rule-of-five-plans Draft, Feasibility, Completeness, Risk, Optimality passes) continue to dispatch sub-agents — they apply distinct lenses worth fresh context. `verification-footer.md` updated to document the new "5 sub-agent verdicts + 1 inline checklist" contract; `verification-dispatch.md` no longer carries the Checklist Pass template.

Net savings: one fewer sub-agent dispatch per plan (~10–30s), same defect coverage.

### Adoption sourcing

These patterns were ported from upstream superpowers v5.0.0 → v5.1.0 (50-day window, 8 patch releases + one major). The fork-side review identified them as high-value alongside lower-priority items (multi-platform support, slash command deprecation, code-reviewer agent consolidation) that we deliberately skipped given our different harness surface.

**Files Modified:** 14 files across the worktree-create flow (`skills/using-git-worktrees/SKILL.md` + 2 references), the worktree-finish flow (`skills/finishing-a-development-branch/SKILL.md` + `worktree-cleanup.md`), the plan-verification flow (`skills/writing-plans/SKILL.md` + 3 references), plus release artifacts (`.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `CHANGELOG.md`, `RELEASE-NOTES.md`) and the planning doc (`docs/plans/2026-05-09-worktree-detection-and-inline-plan-review.md`).

## v5.6.4 (2026-05-09) - Beads Fork

Three adoptions from the Claude Code 2.1.120–2.1.138 release window. Minimum supported Claude Code version is now 2.1.133.

### `effort: high` skills and commands bumped to `effort: xhigh`

Claude Code 2.1.117 made `xhigh` the default effort level on Opus 4.7 (Opus 4.6 and Sonnet 4.6 default to `high`). Anthropic's published guidance is *"start with `xhigh` for coding and agentic use cases"* on Opus 4.7. Skill `effort:` frontmatter is a strict override of session effort (not a floor), so every `effort: high` pin was silently downgrading Opus 4.7 sessions below the recommended depth — including capping rule-of-five passes inside the `xhigh` review agents back down to `high`. The `effort: xhigh` pin we set on `code-reviewer` and `epic-verifier` in v5.6.3 was therefore less effective than advertised.

This release bumps all 15 skills and commands previously at `effort: high` to `effort: xhigh`:

- All three rule-of-five variants (`rule-of-five-code`, `rule-of-five-tests`, `rule-of-five-plans`)
- Quality gates: `verification-before-completion`, `systematic-debugging`, `epic-verifier` (skill), `multi-review-aggregation`
- Workflow skills: `subagent-driven-development`, `writing-plans`, `brainstorming`, `writing-skills`, `test-driven-development`, `receiving-code-review`, `finishing-a-development-branch`
- Slash command: `/cr`

`xhigh` falls back to the highest supported level (`high`) on Opus 4.6 and Sonnet 4.6 per Claude Code's documented model-aware effort handling, so this is a no-op for those models. The change is observable only on Opus 4.7, where it stops the silent downgrade.

The 10 skills/commands at `effort: medium` are unchanged — they're deliberate downgrades for routing/mechanical work (`using-superpowers`, `using-git-worktrees`, `beads`, `dispatching-parallel-agents`, `requesting-code-review`, `executing-plans`, `commands/{brainstorm,write-plan,plan2beads,execute-plan}`).

Sources for the policy decision:
- [Claude Code Model Configuration docs](https://code.claude.com/docs/en/model-config) — *"As of v2.1.117, the default effort is `xhigh` on Opus 4.7 and `high` on Opus 4.6 and Sonnet 4.6."*
- [Effort levels in the Claude API docs](https://platform.claude.com/docs/en/build-with-claude/effort) — *"Start with `xhigh` for coding and agentic use cases."*
- [Best practices for using Claude Opus 4.7 with Claude Code](https://claude.com/blog/best-practices-for-using-claude-opus-4-7-with-claude-code)

### Subagent skill discovery actually works (min Claude Code 2.1.133)

Before 2.1.133, plugin subagents could not load skills via the `Skill` tool — the `skills:` frontmatter on `agents/code-reviewer.md` and `agents/epic-verifier.md` (`rule-of-five-code`, `rule-of-five-tests`) was advertised but silently inert from inside the agent. 2.1.133 fixed this. The agents themselves are unchanged; they just stop being misleading. Agent methodology continues to load via `Glob + Read` for now (separate decision).

`CLAUDE.md` minimum bumped from 2.1.111 to 2.1.133. The previous floor (2.1.111 for `effort: xhigh`, 2.1.118 for `claude plugin tag`, 2.1.119 for `duration_ms`) is still required and still listed in the version note.

### Audit hook records active effort level

`hooks/log-file-modification.sh` now extracts `.effort.level` from the PostToolUse hook input JSON (added in Claude Code 2.1.133) and writes it into `temp/file-modifications.log` between the tool name and `duration_ms`:

```
2026-05-09T12:34:56Z Edit effort=xhigh 1234ms /path/to/file
```

Forensic value when reviewing why a particular edit was poor — you can see whether the model was operating at `medium`, `high`, `xhigh`, etc. when it ran. Older Claude Code versions omit the field; the line records `effort=-` and is still parseable.

**Files Modified (21):** `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `hooks/log-file-modification.sh`, `CLAUDE.md`, `AGENTS.md`, `CHANGELOG.md`, `RELEASE-NOTES.md`, `commands/cr.md`, `skills/{rule-of-five-code,rule-of-five-tests,rule-of-five-plans,test-driven-development,systematic-debugging,finishing-a-development-branch,epic-verifier,brainstorming,writing-plans,receiving-code-review,writing-skills,verification-before-completion,subagent-driven-development,multi-review-aggregation}/SKILL.md`

## v5.6.3 (2026-04-24) - Beads Fork

Three small adoptions from the Claude Code 2.1.108–2.1.119 release window.

### Review agents bumped to `effort: xhigh` (Opus 4.7)

`agents/code-reviewer.md` and `agents/epic-verifier.md` now declare `effort: xhigh` instead of `effort: high`. Opus 4.7 introduced `xhigh` (between `high` and `max`) in Claude Code 2.1.111. Review agents have no feedback loop — reasoning depth is the quality lever — so the extra depth is warranted. When the inherited model does not expose `xhigh`, the level degrades to the model's highest supported effort. Implementation agents remain at default effort.

### `log-file-modification.sh` records tool duration

The PostToolUse audit hook now reads `duration_ms` from the hook input JSON (added in Claude Code 2.1.119) and appends it to `temp/file-modifications.log` between the tool name and the file path. Older Claude Code versions simply record `-ms`. Makes it possible to spot slow Edit/Write calls (format-on-save cycles, large files) in the audit trail.

### Release tagging documented

New "Releasing" section in `CLAUDE.md` documenting `claude plugin tag` (Claude Code 2.1.118+). The command validates `plugin.json` version against any enclosing marketplace entry before creating a `superpowers-bd--v{version}` tag. Replaces implicit manual tagging.

### Version-sync helper

New `scripts/sync-plugin-version.sh` reads the version from `plugin.json` and writes it into `marketplace.json`. Prevents the drift we just had to fix manually (5.6.2 vs 5.6.3). The CLAUDE.md "Releasing" workflow now calls it between the version bump and `claude plugin tag`.

### Doc hygiene

- `CLAUDE.md` updated: plugin version `5.6.0 → 5.6.3`; minimum Claude Code version `2.1.73 → 2.1.111` (with notes on graceful degradation of `claude plugin tag` and `duration_ms` on older versions). Releasing section rewritten to show the full `bump → sync → commit → tag` loop.
- `AGENTS.md` version lines brought in line with `CLAUDE.md` (was claiming `5.4.0` / `2.1.73`). Structural divergence between the two files left untouched — separate editorial decision.
- `.claude-plugin/marketplace.json` version synced to `5.6.3` (was stale at `5.6.2`). `claude plugin tag --dry-run` confirms plugin.json and marketplace.json agree.
- `CHANGELOG.md` backfilled with `[5.6.2]` and `[5.6.3]` entries in Keep-a-Changelog format plus updated compare links. `5.6.1` was never released.

**Files Modified (10):** `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `agents/code-reviewer.md`, `agents/epic-verifier.md`, `hooks/log-file-modification.sh`, `scripts/sync-plugin-version.sh` (new), `CLAUDE.md`, `AGENTS.md`, `CHANGELOG.md`, `RELEASE-NOTES.md`

## v5.6.2 (2026-04-14) - Beads Fork

Closes the worst subagent-driven-development failure mode: mid-wave compaction silently truncating orchestrator state (background Task IDs, wave file map, reviewer dispatches). Adopts the `PreCompact` hook decision-block capability introduced in Claude Code 2.1.105.

### PreCompact Hook Blocks Mid-Wave Compaction

New `hooks/pre-compact.sh` returns `{"decision":"block","reason":"..."}` when any `temp/sdd-wave-active-{epic_id}.flag` file exists in the project's temp directory. The block reason embeds the epic ID, the failure explanation, and recovery instructions (delete the stale flag file or set `SDD_ALLOW_COMPACT=1`).

`wave-orchestration.md` now writes the flag at dispatch start (alongside the wave file map build) and removes it at wave cleanup and COMPLETE cleanup. Between waves the flag is absent — checkpoint-based recovery still works normally since that's exactly when compaction is safe.

**Escape hatch:** `SDD_ALLOW_COMPACT=1` env var bypasses the block. Use when the flag is stale from a crashed session or when the user has explicitly accepted the loss.

**Why this matters:** Before this change, users who ran `/compact` during a wave — or hit auto-compaction — silently destroyed the orchestrator's in-memory wave state, wasted the wave's tokens, and had no diagnostic signal beyond "the next wave behaves strangely." Now the failure mode is loud and recoverable: the hook refuses, tells the user exactly why, and prints the override command.

**Requires Claude Code 2.1.105+** for `PreCompact` decision-block support.

**Files Modified (3):** `hooks/pre-compact.sh` (new), `hooks/hooks.json`, `skills/subagent-driven-development/wave-orchestration.md`

## v5.6.0 (2026-04-06) - Beads Fork

Integrates OpenAI's Codex plugin as a cross-model "second opinion" reviewer across `/cr`, rule-of-five-code, rule-of-five-plans, and rule-of-five-tests. When the codex plugin is installed, each review surface automatically dispatches a parallel Codex adversarial review alongside existing Claude reviewers. Codex output is presented in a distinct section, preserving its native structured format. All integration points degrade gracefully when codex is absent.

### Codex Cross-Model Review

Session-start detection checks `installed_plugins.json` for `codex@openai-codex`, verifies readiness via `codex-companion.mjs setup --json` (with 5s timeout guard), and exports `CODEX_REVIEW_AVAILABLE=1` and `CODEX_INSTALL_PATH` via `CLAUDE_ENV_FILE`. Downstream skills/commands check this env var before dispatching.

**`/cr` integration:** New Step 6b dispatches Codex adversarial review in the same parallel message as Claude reviewers. Scope mapping table translates all 6 `/cr` modes (uncommitted, last commit, since push, branch diff, custom, PR) into `--base`/`--scope` flags for `codex-companion.mjs`. Step 7 restructured as a unified presentation gate — waits for ALL reviews before returning, fixing the N=1 early exit bug.

**Rule-of-five integration:** All 3 variants (code, plans, tests) dispatch a background Codex adversarial review when pass 1 starts. After pass 5 completes, a synchronous gate waits for the Codex result before presenting. If Codex fails or times out, a brief unavailability note is appended.

**Key design decisions:**
- Dedicated cross-model pass (not pooled) — Codex is structurally separate from Claude reviewers
- Adversarial mode only — maximizes diversity since Claude already covers standard review
- Both output formats preserved — Codex JSON in distinct section, Claude markdown unchanged
- Advisory only — Codex does not participate in verdict or severity voting

**Validated by dogfooding:** During planning, Codex adversarial review of our own integration plan found 3 real bugs (2 high, 1 medium) that 5 passes of Claude rule-of-five review missed — scope mismatch, N=1 early exit, missing delivery mechanism. Zero false positives.

**Files Modified (6):** `hooks/session-start.sh`, `commands/cr.md`, `skills/rule-of-five-code/SKILL.md`, `skills/rule-of-five-plans/SKILL.md`, `skills/rule-of-five-tests/SKILL.md`, `.claude-plugin/plugin.json`

## v5.5.8 (2026-03-30) - Beads Fork

Migrated all `TaskOutput` references to `Read` on agent output files. `TaskOutput` was deprecated in Claude Code 2.1.83 — the new pattern awaits background agent completion notifications, then uses `Read` on the agent's output file path.

**Files Modified (5):** `skills/subagent-driven-development/SKILL.md`, `skills/subagent-driven-development/background-execution.md`, `skills/subagent-driven-development/failure-recovery.md`, `commands/cr.md`, `README.md`

## v5.5.7 (2026-03-23) - Beads Fork

Added git bisect as a regression-hunting technique in systematic-debugging Phase 1.

### Git Bisect Reference for Systematic Debugging

New reference file (`skills/systematic-debugging/references/git-bisect.md`) adds automated regression pinpointing via `git bisect run` to Phase 1's "Check Recent Changes" step. Designed for multi-developer repos where pulling main introduces regressions across many commits.

**When it triggers:** Bug is a regression + >10 commits to search + reproducible with a script. All three conditions must hold — otherwise normal diff reading is faster.

**Key features:**
- Step-by-step procedure respecting Bash safety rules (separate tool calls, no chaining)
- Test script pattern with exit code conventions (0 = good, 125 = skip build failures, 1 = bad)
- Monorepo pathspec filtering (`-- packages/api/`) to limit bisect to affected packages
- Safety table: stash handling, `/tmp/` script storage, crash recovery, timeout guidance
- Edge cases: merge commits (`--first-parent`), flaky tests, multiple good commits

**Files Modified (3):** `skills/systematic-debugging/references/git-bisect.md` (new), `skills/systematic-debugging/references/phase-1-investigation.md`, `skills/systematic-debugging/SKILL.md`

## v5.5.5 (2026-03-20) - Beads Fork

Two changes: deterministic effort levels for all skills/commands, and a fix for multi-reviewer report persistence.

### Explicit Effort Frontmatter on All Skills and Commands

Added `effort` frontmatter to all 20 skills and 5 commands (new in Claude Code 2.1.80). Every skill now has a deterministic effort level regardless of session state — quality gates are always protected, and mechanical operations stay efficient.

| Effort | Count | Skills/Commands |
|--------|-------|-----------------|
| `high` | 15 | rule-of-five-code/plans/tests, verification-before-completion, receiving-code-review, multi-review-aggregation, epic-verifier, brainstorming, writing-plans, writing-skills, TDD, systematic-debugging, SDD, finishing-a-development-branch, `/cr` |
| `medium` | 10 | dispatching-parallel-agents, executing-plans, using-git-worktrees, requesting-code-review, using-superpowers, beads, `/brainstorm`, `/write-plan`, `/execute-plan`, `/plan2beads` |

**Design principle:** `high` protects complex skills from users running at `/effort low`. `medium` prevents simple operations from wasting tokens when users are at `high` (the default). No omissions — the skill author knows what effort level the skill needs.

**Files Modified (25):** All `skills/*/SKILL.md` files and all `commands/*.md` files.

### Fix Multi-Reviewer Report Persistence (/cr N)

Background code-reviewer subagents could not persist reports when `disallowedTools` enforcement landed in Claude Code 2.1.78. Reviewers were instructed to use `cat <<HEREDOC > file` (shell redirect), but:
1. `disallowedTools: [Write]` now actually enforced — Write tool blocked
2. `reject-compound-commands.sh` hook blocks `>` redirect operator
3. CLAUDE.md Bash Safety rules say "never use redirects"

Replaced `cat` with `tee` heredoc (`tee file <<'DELIM'`), which passes all restrictions: `tee` is a command (not a redirect operator), runs via Bash tool (not Write), and heredocs are explicitly allowed by the hook.

**Files Modified (1):** `commands/cr.md`

## v5.5.4 (2026-03-19) - Beads Fork

Three small fixes improving review quality, plan execution flow, and plugin compatibility.

### Review Agents: effort: high for Deeper Reasoning

Added `effort: high` frontmatter to code-reviewer and epic-verifier agents. Review agents have no feedback loops — reasoning depth IS quality. Implementation agents intentionally left at default (feedback loops exist via TDD cycles).

**Files Modified (2):** `agents/code-reviewer.md`, `agents/epic-verifier.md`

### plan2beads: Auto-Execute Epic on 1M Context

The plan2beads command previously told the user to run `/clear` then "execute epic" after converting a plan. On 1M context there's no need to clear — the command now proceeds directly to epic execution, removing a manual intervention step.

**Files Modified (1):** `commands/plan2beads.md`

### Plugin: Fix marketplace.json Schema for claude plugin validate

Claude Code 2.1.77 added `claude plugin validate` with strict schema checks. Our `marketplace.json` had a root-level `description` key that should have been under `metadata.description`. Fixed to pass validation.

**Files Modified (1):** `.claude-plugin/marketplace.json`

## v5.5.1 (2026-03-13) - Beads Fork

### Writing Plans: Context-Aware Pauses for 1M Context

Removes unnecessary `/compact` and `/clear` pauses from the planning workflow when running on 1M context, eliminating two manual user interventions per planning session.

**Problem:** The writing-plans skill unconditionally paused twice during the workflow — once after writing the draft plan (requiring `/compact` + "continue") and once after plan2beads conversion (requiring `/clear` + "execute epic"). These pauses were needed to reclaim context on 200k windows, but with 1M context there's ample headroom to continue directly.

**Solution:** Context-aware pause detection using the same `[1m]` model ID suffix check already used by SDD:

| Pause Point | Standard (200k) | Extended (1M) |
|-------------|-----------------|---------------|
| After draft plan saved | `/compact` + wait for "continue" | Proceed directly to verification |
| After plan2beads conversion | `/clear` + wait for "execute epic" | Proceed directly to execution |

**Files Modified (5):**
- `skills/writing-plans/SKILL.md` — task 1 now checks model ID, two-path behavior for compact pause
- `skills/writing-plans/references/announcements-protocol.md` — split "After Draft Plan Saved" into Extended/Standard sections
- `skills/writing-plans/references/execution-handoff.md` — two workflow diagrams (streamlined 1M vs compaction 200k), Step 3 context-aware
- `skills/writing-plans/references/verification-dispatch.md` — updated dispatch flow description
- `skills/writing-plans/references/task-enforcement-examples.md` — updated sub-agent dispatch description

## v5.5.0 (2026-03-13) - Beads Fork

### SDD: Context-Aware Wave Cap for 1M Context

Raises the default wave cap from 3 to 5 when the orchestrator runs on Opus 4.6 with 1M context, enabling wider waves and fewer round-trips for large epics.

**Problem:** The wave cap of 3 was calibrated for 200k context windows (validated by arXiv 2512.08296 + 2505.23946). Opus 4.6 now ships with 1M context by default — 5x more headroom — but the orchestrator was still capped at 3 tasks per wave, leaving significant throughput on the table.

**Investigation:** Dispatched test subagents to verify context windows across models:
- Opus subagents: `claude-opus-4-6[1m]` — **1M context confirmed**
- Sonnet subagents: `claude-sonnet-4-6` — 200k (no `[1m]` suffix)
- Haiku subagents: `claude-haiku-4-5-20251001` — 200k (no `[1m]` suffix)

The `[1m]` suffix in the model ID is a reliable detection signal available in the system prompt.

**Solution:** Two-tier context system — orchestrator self-detects from its model ID:

| Parameter | Standard (200k) | Extended (1M) |
|-----------|-----------------|---------------|
| `BUDGET_PER_WAVE` | 9 | 15 |
| Default wave cap | 3 | 5 |
| Range | 1–10 | 1–10 |
| Pro/api cap | 3 | 3 |

Effective wave sizes with 1M context (`floor(15/avg_weight)`):

| Complexity Mix | Standard (200k) | Extended (1M) |
|----------------|-----------------|---------------|
| All simple | 9 (capped by parallel) | **10** |
| All standard | 4 | **7** |
| Mixed standard/complex | 3 | **6** |
| All complex | 3 | **5** |

Context budget at 1M: wave of 7 standard tasks ≈ 200k tokens/wave → ~4.8 waves → 34 tasks before context pressure. Plenty of headroom.

**Rule-of-five-plans review** found and fixed: bd sql failure and fallback paths used `DEFAULT_CAP` without capping at `max_parallel` — could tell user "wave cap 5" when only 2 tasks are ready.

**Files Modified (5):**
- `skills/subagent-driven-development/SKILL.md` — context tier detection (step 4), two-tier wave cap section with formula, AskUserQuestion, effective sizes table, edge cases
- `skills/subagent-driven-development/checkpoint-recovery.md` — `context_tier` field in checkpoint schema, recovery logic defaults missing field to "standard"
- `skills/subagent-driven-development/dispatch-and-conflict.md` — updated cap comments to reference both context tiers
- `skills/subagent-driven-development/background-execution.md` — updated default wave cap reference
- `skills/subagent-driven-development/example-workflow.md` — updated to show extended context flow with `[1m]` detection

### Code Review: Always Aggregate, Repo Rules, Stale Reference Checks

Three improvements to the code review pipeline: removes the fast-path shortcut from multi-review aggregation, adds repo policy rule loading and stale reference detection to the reviewer methodology, and simplifies the PR review flow.

**Problem 1 — Fast path lost findings:** When all N reviewers unanimously approved, aggregation was skipped. But unanimous approval doesn't mean identical findings — reviewers may report different Minor issues, Suggestions, or Not Checked areas. Skipping aggregation lost the union of observations.

**Problem 2 — Reviewer blind spots:** Code reviewers had no mechanism to discover project-specific rules (`.claude/rules/*.md`), couldn't detect stale imports referencing deleted files, and could leave Critical/Important findings without actionable fix guidance.

**Solution:**

1. **Always Aggregate** — Removed fast-path skip. When N>1 reviewers succeed, aggregation always runs to preserve the union of all findings, uncovered paths, and not-checked areas. Added explicit Uncovered Paths and Not Checked sections to aggregated output format.
2. **Repo Policy Rules** — Reviewer step 4 now globs for `.claude/rules/*.md` and loads them as additional review inputs. Violated rules are treated the same as violated requirements in the precision gate. Rules Consulted section added to output.
3. **Stale Reference Checks** — New step 7 greps the codebase for imports/references to deleted files from the diff. Remaining references flagged as findings (typically Important severity).
4. **Mandatory Fixes** — Critical and Important findings must now include a concrete fix (code snippet, patch shape, or precise implementation direction).
5. **PR Review Flow** — Simplified and tightened the `/cr` command's PR review instructions.

**Files Modified (19):**
- `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` — version bump to 5.5.0
- `commands/cr.md` — simplified PR review flow instructions
- `skills/multi-review-aggregation/SKILL.md` — removed fast-path section, added Uncovered Paths/Not Checked to output
- `skills/multi-review-aggregation/aggregator-prompt.md` — added Uncovered Paths/Not Checked aggregation rules and output sections
- `skills/multi-review-aggregation/references/dispatch-code.md` — removed fast-path code path
- `skills/multi-review-aggregation/references/metrics-and-cost.md` — updated cost estimates (aggregation always runs)
- `skills/requesting-code-review/code-reviewer.md` — added steps 4 (repo rules), 7 (stale refs), mandatory fixes, Rules Consulted output section
- `skills/subagent-driven-development/background-execution.md` — removed fast-path comment in pipeline diagram and dispatch code
- `skills/subagent-driven-development/example-workflow.md` — updated example to show aggregation instead of fast-path skip
- `skills/subagent-driven-development/metrics-tracking.md` — updated aggregation comment

### Beads: Replace Deprecated `bd sync` with Dolt Commands

Updates all beads documentation and adds a SessionEnd hook, reflecting the `bd sync` deprecation in beads v0.58.0.

**Problem:** The beads skill, reference files, CLAUDE.md, and AGENTS.md all referenced `bd sync` — a command that was deprecated and made a no-op in beads v0.58.0. The session end protocol instructed Claude to run a command that did nothing. Additionally, there was no automatic persistence on session exit.

**Solution:**

1. **SessionEnd Hook** — New `hooks/session-end.sh` runs `bd dolt commit` on session exit as a safety net for non-default auto-commit configs (`batch`/`off`). With the default `dolt.auto-commit: on`, every write command already auto-commits via `PersistentPostRun` — the hook is redundant but harmless. Requires Claude Code >= 2.1.74 (earlier versions killed SessionEnd hooks after 1.5s).
2. **Beads Skill Rewrite** — Removed all `bd sync` references from TL;DR, session end protocol, and reference descriptions. Session end protocol simplified from 6 steps to 5 (no manual sync needed). Reference files rewritten to document Dolt persistence commands, auto-commit configuration, and backup/export.
3. **Minimum Claude Code Version** — Added `Minimum Claude Code: 2.1.73` to CLAUDE.md and AGENTS.md. Before 2.1.73, subagents with `model: opus`/`sonnet`/`haiku` were silently downgraded, making SDD's complexity-based model selection matrix a no-op.

**Files Modified (8):**
- `CLAUDE.md` — added minimum version, replaced `bd sync`, added session-end.sh to directory listing and hooks description
- `AGENTS.md` — updated version to 5.4.0, added minimum version, replaced `bd sync`, added session-end.sh to hooks description
- `hooks/hooks.json` — added SessionEnd hook entry
- `hooks/session-end.sh` — new file (26 lines), defensive `bd dolt commit` with bd/beads existence checks
- `skills/beads/SKILL.md` — removed `bd sync` from TL;DR and session end protocol, updated reference descriptions
- `skills/beads/references/sync-workflow.md` — complete rewrite: Dolt commands, auto-commit config, backup/export, deprecation note
- `skills/beads/references/session-end-details.md` — complete rewrite: auto-commit handles persistence, manual commands for non-default config
- `skills/beads/references/workflow-patterns.md` — replaced `bd sync` with auto-commit note

---

## v5.4.0 (2026-03-12) - Beads Fork

### Feature: Claude Code Capability Adoption (2.1.47–2.1.72)

Adopts six Claude Code capabilities into the plugin to improve subagent observability, skill compliance, and context efficiency. All changes are configuration, markdown, and shell scripts — no application code.

**Problem:** Several Claude Code features released between 2.1.47 and 2.1.72 were available but unused: agent memory instructions, skills preloading via frontmatter, plugin-level settings, SubagentStop hooks, and ExitWorktree. Subagents weren't reading/writing project memory, code reviewers weren't preloading rule-of-five skills, and there was no audit trail for reviewer verdicts.

**Solution:** Six coordinated changes across agents, hooks, prompt templates, and plugin config:

1. **Agent Memory Instructions** — code-reviewer and epic-verifier agents now read project memory at review start (for conventions and past decisions) and record novel patterns at review end. Uses auto-memory language, not TaskUpdate.
2. **Skills Preloading** — Named agents (code-reviewer, epic-verifier) get `skills:` frontmatter to preload rule-of-five variants. SDD prompt templates (implementer, code-quality-reviewer, verifier) get explicit Glob-based path resolution and Read instructions for `general-purpose` subagents that can't use frontmatter preloading.
3. **Plugin Settings** — New `.claude-plugin/settings.json` ships `includeGitInstructions: false`, saving ~500–800 tokens per subagent context. Plugin skills already cover git workflows.
4. **SubagentStop Verdict Audit** — New `hooks/verdict-audit.sh` hook fires on SubagentStop, extracts `agent_type`, `agent_id`, and VERDICT line from `last_assistant_message` via jq, appends to `temp/verdict-audit.log`. Audit-only (always exits 0). Registered in `hooks/hooks.json`.
5. **ExitWorktree Documentation** — Worktree skill updated with ExitWorktree (2.1.72+) as the preferred cleanup mechanism. Quick Reference row, Integration note, and new Section 6 in creation-steps.
6. **Version Bump** — Plugin version 5.3.0 → 5.4.0 in plugin.json and CLAUDE.md. SKILL.md implementer prompt template placeholders updated for rule-of-five paths.

**Gap closures applied during implementation:**
- code-reviewer Memory section: original referenced wrong tool (TaskUpdate) with inverted timing — rewritten
- implementer-prompt: added Glob resolution block for `{rule_of_five_*_path}` placeholders (3/3 reviewer consensus)
- verdict-audit.sh: added `|| true` guard on log append to ensure exit 0 contract

**Files Modified (13):**
- `.claude-plugin/plugin.json` — version bump to 5.4.0
- `.claude-plugin/settings.json` — new file, `includeGitInstructions: false`
- `CLAUDE.md` — version bump to 5.4.0
- `agents/code-reviewer.md` — added `skills:` frontmatter (rule-of-five-code, rule-of-five-tests), Memory section
- `agents/epic-verifier.md` — added `skills:` frontmatter (rule-of-five-code, rule-of-five-tests, verification-before-completion), Memory section
- `hooks/hooks.json` — added SubagentStop hook entry for verdict-audit.sh
- `hooks/verdict-audit.sh` — new file, SubagentStop audit hook (38 lines)
- `skills/epic-verifier/verifier-prompt.md` — added skill-read clarification line
- `skills/subagent-driven-development/SKILL.md` — updated implementer prompt template placeholders
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — added path resolution block and rule-of-five skill application instructions
- `skills/subagent-driven-development/implementer-prompt.md` — added Glob resolution block and expanded rule-of-five instructions with template variables
- `skills/using-git-worktrees/SKILL.md` — added ExitWorktree to Quick Reference and Integration
- `skills/using-git-worktrees/references/creation-steps.md` — added Section 6: Leaving a Worktree

---

## v5.3.0 (2026-03-10) - Beads Fork

### Feature: SDD Status Protocol, File Structure Mapping & Escalation Guidance

Replaces binary PASS/FAIL implementer verdicts with a 4-status protocol (DONE/DONE_WITH_CONCERNS/BLOCKED/NEEDS_CONTEXT), adds file structure mapping to writing-plans, and gives implementers explicit escalation guidance. Enables the SDD controller to route by status: proceed to review, re-dispatch with context, upgrade model, or escalate to human.

**Problem:** Implementers could only report PASS or FAIL. An agent that was stuck, confused, or uncertain had no way to signal this — it would either produce bad work or fail entirely. Plans also lacked a file responsibility mapping, leading to ad-hoc per-task file decisions and wave conflicts.

**Solution:** Three coordinated changes to the SDD pipeline:

1. **Implementer Status Protocol:** Four verdicts with different field sets. DONE/DONE_WITH_CONCERNS include commit/files/tests/scope evidence. BLOCKED/NEEDS_CONTEXT include a blocker description. The controller routes each status differently.
2. **File Structure Mapping:** New section in writing-plans between Plan Document Header and Task Structure. A file responsibility table written before tasks — task decomposition follows file boundaries. Verified through the plan verification checklist and rule-of-five completeness pass.
3. **Escalation Guidance:** "When You're in Over Your Head" section with concrete stop conditions. "Bad work is worse than no work." BLOCKED/NEEDS_CONTEXT verdicts with re-dispatch (max 2 attempts) and human escalation.

**Status routing in controller:**
- **DONE** → spec review → code review pipeline (unchanged)
- **DONE_WITH_CONCERNS** → forward concerns to spec reviewer, then same pipeline
- **NEEDS_CONTEXT** → re-dispatch with additional context (same model, max 2 re-dispatches, then human)
- **BLOCKED** → assess blocker: provide context, upgrade model (haiku→sonnet→opus per tier), break task, or escalate

**Files Modified (9):**
- `skills/writing-plans/SKILL.md` — added File Structure section, checklist item, Remember entry
- `skills/writing-plans/references/file-lists.md` — added authoritative source reference
- `skills/writing-plans/references/verification-dispatch.md` — added File Structure checks to checklist and completeness passes
- `skills/subagent-driven-development/implementer-prompt.md` — added Code Organization, escalation guidance, 4-status verdict, BLOCKED/NEEDS_CONTEXT report template (compressed: 599 words)
- `skills/subagent-driven-development/SKILL.md` — added Handling Implementer Status section, updated state machine (STATUS_ROUTE/RE_DISPATCH/PENDING_HUMAN), updated Quick Start
- `skills/subagent-driven-development/background-execution.md` — status-aware routing in on_implementer_complete, independent report persistence fallback
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — added architecture checks (file responsibility, decomposition, plan alignment)
- `skills/subagent-driven-development/failure-recovery.md` — added Implementer BLOCKED and NEEDS_CONTEXT playbooks with model upgrade, task decomposition, and re-dispatch prompt addendum
- `skills/subagent-driven-development/checkpoint-recovery.md` — added escalated_tasks to schema and recovery logic (default {} for old checkpoints)

---

## Experiment: V4 Mixed-Model Review (2026-03-07)

### Result: INCONCLUSIVE - Ceiling Effect

Mixed-model code review (1xOpus + 2xSonnet) shows no measurable advantage over uniform review (3xSonnet) on the V3 fixture suite.

**Setup:** 15 paired cycles, 90 total reviewer sessions. Same 12-bug + 16-decoy fixture, same generalist prompt. Only variable: model selection.

| Metric | Uniform (3xSonnet) | Mixed (1xOpus+2xSonnet) |
|--------|-------------------|------------------------|
| Mean score | 11.93 | 12.00 |
| Recall | 1.00 | 1.00 |
| Mean FP | 0.07 | 0.00 |
| Cost (units) | 3.0 | 7.0 (+133%) |

Wilcoxon test insufficient (1 non-zero pair of 15). Bootstrap 95% CI on delta: [0.0, 0.2]. Opus found zero bugs that both Sonnet reviewers missed. Root cause: fixture ceiling effect -- both models achieve perfect recall. No production changes made. See `docs/IMPROVEMENTS-ARCHIVE.md` Section 8b for full analysis.

---

## v5.2.0 (2026-03-06) - Beads Fork

### Feature: Configurable Wave Cap for SDD

The SDD wave cap is now configurable instead of hardcoded to 3. Users can specify a wave cap (1–10) in their invocation to experiment with larger waves, while the safe default of 3 is preserved.

**Problem:** The wave cap was hardcoded to 3 after production runs showed 5-agent waves exhausting the orchestrator's context window. Since then, upstream improvements (skill listing no longer re-injected on resume, subagent skill context leak fixed, reduced subagent report sizes) have reduced per-agent context cost, but there was no way to take advantage of it.

**Solution:** Parse optional `wave-cap N` from the user's invocation (e.g., "execute epic hub-abc wave-cap 5"). Default 3, range 1–10, clamped with warning if out of range. Not asked interactively — budget tier remains the only interactive question. Wave cap is stored in the checkpoint for recovery; old checkpoints without `wave_cap` default to 3.

**Files Modified (4):**
- `skills/subagent-driven-development/SKILL.md` — added Wave Cap section, parameterized hardcoded 3 references in Quick Start, state machine, and context recovery
- `skills/subagent-driven-development/dispatch-and-conflict.md` — parameterized cap in algorithm description and pseudocode
- `skills/subagent-driven-development/background-execution.md` — updated max reference to "configured wave cap"
- `skills/subagent-driven-development/checkpoint-recovery.md` — added `wave_cap` to schema, restore list, recovery skip, corrupted checkpoint fallback, and backward compatibility

---

## v5.1.0 (2026-02-13) - Beads Fork

### Feature: Ad-hoc Code Review Command (`/cr`)

New slash command for on-demand code reviews outside the SDD pipeline. Supports single reviewer (`/cr`) or multi-reviewer with aggregation (`/cr N`, max 10).

**Problem:** Code review was only available through the SDD pipeline's built-in review step. Quick reviews of uncommitted changes, single commits, or branch diffs required manually constructing reviewer prompts.

**Solution:** `/cr` walks through scope selection (uncommitted changes, last commit, since last push, branch diff, or custom refs) and requirements source (beads task, commit messages, inline description, or skip), then dispatches review(s). Multi-review mode dispatches N independent reviewers in parallel with `run_in_background: true`, waits for all to complete, and aggregates findings using the canonical `aggregator-prompt.md` with ad-hoc overrides (no beads integration, no machine-readable verdict). Includes: `WORKING_TREE` sentinel for uncommitted changes, fallback chains for `@{push}` and `HEAD~1`, replacement reviewer path for single-failure recovery, and always-aggregate rule (no fast path that drops reports).

**Files Added (2):**
- `commands/cr.md` — slash command definition (193 lines)
- `docs/plans/2026-02-13-review-command-design.md` — design document

**Files Modified (1):**
- `skills/requesting-code-review/SKILL.md` — added Quick Access section pointing to `/superpowers-bd:cr`

---

### Fix: Plugin Namespace Consistency (`superpowers:` → `superpowers-bd:`)

Renamed all runtime skill/command cross-references from legacy `superpowers:` prefix to the correct `superpowers-bd:` prefix matching `plugin.json`.

**Problem:** Plugin manifest declares namespace `superpowers-bd`, but ~25 runtime files still referenced skills and agents using the legacy `superpowers:` prefix. This caused silent resolution failures when Claude Code tried to match fully-qualified skill names.

**Solution:** Updated all runtime cross-references across commands, skills, and references. Historical records (RELEASE-NOTES.md) and other-platform configs (.codex/, .opencode/) intentionally left unchanged.

**Files Modified (25):**
- `commands/brainstorm.md`, `write-plan.md`, `execute-plan.md`, `plan2beads.md` — command references
- `skills/subagent-driven-development/SKILL.md` + 4 reference files — SDD pipeline references
- `skills/epic-verifier/SKILL.md`, `writing-skills/SKILL.md`, `writing-plans/SKILL.md`, `executing-plans/SKILL.md`, `brainstorming/SKILL.md`, `beads/SKILL.md` — skill cross-references
- `skills/writing-skills/references/` (3 files), `writing-plans/references/` (1 file), `executing-plans/references/` (2 files), `systematic-debugging/references/` (1 file) — reference files
- `tests/subagent-driven-dev/go-fractals/plan.md`, `svelte-todo/plan.md` — test fixtures

---

## v5.0.2 (2026-02-12) - Beads Fork

### Fix: Code Reviewer Methodology Deduplication

Eliminated duplicate methodology between `agents/code-reviewer.md` and `skills/requesting-code-review/code-reviewer.md`. The agent body now delegates to the canonical file via self-read instead of duplicating 65 lines of methodology.

**Problem:** Both files contained identical 7-step review methodology, precision gate, severity levels, and evidence protocol. Any edit to one required manually updating the other — drift was inevitable.

**Solution:** `agents/code-reviewer.md` body replaced with a 4-line self-read instruction: Glob for `**/requesting-code-review/code-reviewer.md`, Read, follow. The canonical methodology lives in one place. The parity test (`test-reviewer-prompt-parity.sh`) now verifies the delegation contract instead of content identity.

**Files Modified (2):**
- `agents/code-reviewer.md` — replaced duplicated methodology with self-read delegation
- `tests/claude-code/test-reviewer-prompt-parity.sh` — updated to verify delegation contract

---

### Fix: Lone Finding Downgrade Scoped to Minor Only

Changed multi-review aggregation so lone Critical and Important findings are never downgraded. Previously, any lone finding (found by only 1 of N reviewers) was downgraded one severity level, which could bury real bugs.

**Problem:** A genuine Important logic error found by one reviewer became Minor after aggregation. The security/data-loss exception protected the worst cases, but non-security bugs at Critical or Important severity were still silently softened.

**Solution:** Only Minor lone findings are downgraded (to Suggestion). Critical and Important lone findings keep their original severity — a real bug found by one reviewer is still a real bug. The security/data-loss exception remains for Minor findings.

**Files Modified (4):**
- `skills/multi-review-aggregation/SKILL.md` — severity voting table
- `skills/multi-review-aggregation/references/aggregation-details.md` — detailed rules and prose
- `skills/multi-review-aggregation/aggregator-prompt.md` — aggregator sub-agent prompt
- `skills/multi-review-aggregation/references/output-provenance.md` — provenance annotation examples

---

### Fix: Explicit base_sha Capture in SDD Pipeline

Added explicit documentation for when and where `base_sha` and `head_sha` are captured during wave dispatch and review pipeline.

**Problem:** `base_sha` and `head_sha` were used in review dispatch pseudocode but never assigned — orchestrators had to improvise capture timing, risking incorrect diff ranges.

**Solution:** `wave_base_sha` captured via `git rev-parse HEAD` before any implementer dispatches, stored per-task. `head_sha` extracted from implementer's `COMMIT` verdict field in `on_implementer_complete`, then retrieved explicitly in `on_spec_review_pass`. Known limitation documented: parallel commits in same wave cause bounded diff noise (non-overlapping files by design).

**Files Modified (3):**
- `skills/subagent-driven-development/background-execution.md` — dispatch phase capture, event handler retrieval
- `skills/subagent-driven-development/dispatch-and-conflict.md` — wave_base_sha in parallel dispatch pseudocode
- `skills/subagent-driven-development/context-loading.md` — documented capture timing in orchestrator fields table

---

## v5.0.1 (2026-02-12) - Beads Fork

### Enhancement: Context Recovery for Plan Verification

Added a `/compact` checkpoint between plan writing and verification in the writing-plans skill. After the draft plan is saved to disk, the skill shows a copy-pasteable `/compact` command that frees research context before the 6 verification steps begin.

**Problem:** After heavy codebase research during planning, context approaches exhaustion before verification (checklist + 5 rule-of-five-plans passes) can run. Research on LLM self-evaluation bias (Wataoka 2024, Xu ACL 2024, Jain 2025) shows same-context self-review suffers from perplexity-based familiarity, autoregressive conditioning, and agreeableness bias. Compaction removes 96-98% of priming context while preserving task state.

**Solution:** After task 1 (Write Draft Plan) saves the plan file, the skill outputs a `/compact` command with targeted instructions: retain the plan path and verification protocol, drop all research findings, approach comparisons, and decision rationale. The plan on disk is the SSOT — each verification pass re-reads it fresh.

**Why /compact over /clear:** 8-analyst consensus (LLM bias, Anthropic best practices, implementation complexity, UX friction, token budget, multi-review research, two devil's advocates). /compact preserves task enforcement model (tasks survive), avoids Issue #20797 (task orphaning after /clear), and requires ~15 lines vs ~100+ for /clear. Quality difference is untested — /clear remains the upgrade path if empirical data warrants it.

**Files Modified (2):**
- `skills/writing-plans/SKILL.md` — compact checkpoint after task 1
- `skills/writing-plans/references/announcements-protocol.md` — announcement template with example

---

## v5.0.0 (2026-02-11) - Beads Fork

### Feature: Artifact-Specific Rule-of-Five Variants (#16)

The single `rule-of-five` skill has been split into three artifact-aware variants, each with tailored 5-pass definitions.

**Problem:** The original rule-of-five applied code-centric passes (Correctness, Edge Cases) to all artifacts. Plans, skills, and test files have different quality dimensions — a plan needs feasibility and risk analysis, not edge case handling.

**Solution:** Three variants with consistent naming:

| Variant | Passes | Use for |
|---------|--------|---------|
| `rule-of-five-code` | Draft, Correctness, Clarity, Edge Cases, Excellence | Code files (renamed from `rule-of-five`) |
| `rule-of-five-plans` | Draft, Feasibility, Completeness, Risk, Optimality | Plans, design docs, skills |
| `rule-of-five-tests` | Draft, Coverage, Independence, Speed, Maintainability | Test files |

**Routing:** Callers pick the variant by artifact type. The epic-verifier auto-routes: code files get `rule-of-five-code`, test files (`*test*`, `*spec*`, `tests/`) get `rule-of-five-tests`.

**Callers updated (~25 files):**
- `writing-plans` — 7 mandatory tasks now use plans variant (Feasibility/Completeness/Risk/Optimality instead of Correctness/Clarity/Edge Cases/Excellence)
- `executing-plans` — routes to code or tests variant based on file type
- `writing-skills` — skills are plans, now use plans variant
- `epic-verifier` agent — auto-routes per file type
- `plan2beads` — verification template uses code variant
- `subagent-driven-development` — implementer prompt routes per file type

**New Files (2 skill directories):**
- `skills/rule-of-five-plans/SKILL.md` + `references/`
- `skills/rule-of-five-tests/SKILL.md` + `references/`

**Renamed:**
- `skills/rule-of-five/` → `skills/rule-of-five-code/` (SKILL.md updated, references preserved)

**Modified (~25 files):**
- `CLAUDE.md`, `AGENTS.md`, `README.md` — directory listing and documentation
- `agents/epic-verifier.md` — variant-aware routing
- `commands/plan2beads.md` — verification template
- `skills/epic-verifier/SKILL.md` + `verifier-prompt.md`
- `skills/executing-plans/SKILL.md` + 2 references
- `skills/subagent-driven-development/SKILL.md` + `implementer-prompt.md`
- `skills/writing-plans/SKILL.md` + 4 references
- `skills/writing-skills/SKILL.md` + 2 references

---

### Roadmap Complete (v6.9)

All 9 active improvement items are DONE. The current roadmap is now complete — no open work items remain, for now!

**Changes:**
- P6, P7, P8 sections all marked DONE (empty)
- #31 (validation tests) and #36 (per-subagent effort) demoted to Icebox — both blocked on external conditions
- #9 (parallel bd queries) and #32 (batch lookups) removed as obsolete — SQLite migration eliminated the performance problems they targeted
- New **Watch List** section: 6 iceboxed items with specific upstream triggers and "How to check" instructions for periodic review
- "Next up" now reads: "None — roadmap complete"

---

### Key Decisions

- **Three variants, no router** — Each caller picks the variant explicitly. A router skill would add indirection without value since the artifact type is always known at the call site.
- **Plans variant for skills** — Skills are design documents, not code. Feasibility/Completeness/Risk/Optimality are more useful than Correctness/Edge Cases for skill authoring.
- **Rename over alias** — `rule-of-five` → `rule-of-five-code` with no backward compatibility shim. Clean break prevents ambiguity about which variant to use.
- **Roadmap complete, not abandoned** — Watch List with triggers keeps deferred items visible without cluttering the active roadmap.

### Files Changed (~30)

**New Files (2 directories):**
- `skills/rule-of-five-plans/` (SKILL.md + references)
- `skills/rule-of-five-tests/` (SKILL.md + references)

**Renamed (1 directory):**
- `skills/rule-of-five/` → `skills/rule-of-five-code/`

**Modified (~25):**
- Plugin manifests (version bump to 5.0.0)
- `CLAUDE.md`, `AGENTS.md`, `README.md`
- `SUPERPOWERS-BD-COMPREHENSIVE-IMPROVEMENTS.md` (v6.9, roadmap complete)
- `docs/IMPROVEMENTS-ARCHIVE.md` (closure notes for #9, #31, #32, #36)
- 2 agent/command files, 8 skill SKILL.md files, ~10 skill reference files

---

## v4.6.0 (2026-02-11) - Beads Fork

### Feature: Checkpoint-Based Context Window Recovery for SDD

Automatic checkpoint and recovery system that lets SDD epics survive context window exhaustion (auto-compact, `/clear`, or session crashes) without losing orchestration state.

**Problem:** During long-running SDD epics (5+ waves), the orchestrator's context window could exhaust despite good data hygiene. Auto-compact would summarize context, losing critical state like budget tier, wave receipts, and running metrics. The previous "Compaction Safety Net" (`CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=70`) didn't actually work.

**Solution:** Write a checkpoint file after every wave CLOSE, with automatic recovery via the SessionStart hook.

**How it works:**

| Scenario | What happens |
|----------|-------------|
| Normal (no compaction) | Waves run back-to-back. Checkpoint written but never read. |
| Auto-compact mid-epic | SessionStart(compact) fires → hook detects checkpoint → injects `<sdd-checkpoint-recovery>` → orchestrator reads checkpoint → resumes at next wave |
| `/clear` | SessionStart(clear) fires → hook injects recovery notice → user types "execute epic {id}" → INIT loads checkpoint → resumes |
| Crashed session | SessionStart(startup) fires → hook injects recovery notice → user can resume |

**Checkpoint schema** (`temp/sdd-checkpoint-{epic_id}.json`):
- `epic_id`, `wave_completed`, `budget_tier`
- `wave_receipts[]` (2-line receipt strings)
- `closed_issues[]`, `epic_tokens`, `epic_tool_uses`, `epic_cost`
- `timestamp`

**Edge cases handled:** Corrupted checkpoint (fall back to beads), stale checkpoint (different epic ignored), partial wave (reset in_progress tasks), multiple checkpoints (most recent by mtime).

**Quick Start reordered:** Load epic → checkpoint check → budget tier (was: budget tier → load epic). Prevents asking budget tier before discovering a checkpoint already has it.

**Replaces:** "Compaction Safety Net" section with broken `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=70` env var.

**Files Added (1):**
- `skills/subagent-driven-development/checkpoint-recovery.md` — schema, write timing, recovery logic, edge cases

**Files Modified (5):**
- `hooks/session-start.sh` — checkpoint detection in `temp/`, `<sdd-checkpoint-recovery>` injection (+33 lines)
- `skills/subagent-driven-development/SKILL.md` — INIT checkpoint check, Quick Start reorder, state machine annotations, Context Window Management section, companion file link
- `skills/subagent-driven-development/wave-orchestration.md` — Checkpoint Write and COMPLETE Cleanup sections
- `skills/subagent-driven-development/metrics-tracking.md` — COMPLETE Cleanup note
- `skills/subagent-driven-development/failure-recovery.md` — Compaction or Clear Recovery playbook

---

### Fix: Remove Permission-Triggering Shell Patterns from Skills

Systematic elimination of shell syntax patterns that trigger Claude Code's permission deny-list across 19 skill and prompt files.

**Problem:** Skill files and subagent prompts contained shell examples using heredocs (`<<EOF`), pipes (`|`), command substitutions (`$()`), `||`, and `&&` chaining. Claude Code's permission system pattern-matches raw command strings before shell parsing, so even examples inside markdown code blocks triggered approval prompts when agents copied them.

**Solution:** Three targeted passes across the codebase:

1. **Heredocs and pipes in subagent prompts** (9c613c8) — Replaced `cat <<EOF ... EOF` with direct `Write` tool instructions. Replaced `cmd | jq` pipes with sequential "run cmd, then parse" instructions. Affected: 6 SDD prompt templates + aggregator prompt.

2. **Command substitutions, pipes, and `||` in skill references** (cdfc84f) — Replaced `$(cmd)` with "run cmd, capture output" phrasing. Replaced `cmd1 || cmd2` fallback patterns with "if cmd1 fails, try cmd2" instructions. Affected: 8 skill/reference files across beads, finishing-a-development-branch, requesting-code-review, systematic-debugging, using-git-worktrees, writing-plans.

3. **`&&` chaining in skill examples** (bc71a1d) — Replaced `cmd1 && cmd2` with separate sequential instructions. Affected: 5 files including simplifier-dispatch-guidance, worktree-cleanup, pre-merge-simplification.

**Files Modified (19):**
- `skills/subagent-driven-development/implementer-prompt.md`
- `skills/subagent-driven-development/spec-reviewer-prompt.md`
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md`
- `skills/subagent-driven-development/background-execution.md`
- `skills/subagent-driven-development/context-loading.md`
- `skills/subagent-driven-development/verification-and-evidence.md`
- `skills/subagent-driven-development/simplifier-dispatch-guidance.md`
- `skills/multi-review-aggregation/aggregator-prompt.md`
- `skills/epic-verifier/verifier-prompt.md`
- `skills/requesting-code-review/SKILL.md`
- `skills/finishing-a-development-branch/SKILL.md`
- `skills/finishing-a-development-branch/references/pre-merge-simplification.md`
- `skills/finishing-a-development-branch/references/worktree-cleanup.md`
- `skills/beads/references/workflow-patterns.md`
- `skills/systematic-debugging/references/phase-1-investigation.md`
- `skills/systematic-debugging/references/root-cause-tracing.md`
- `skills/using-git-worktrees/references/creation-steps.md`
- `skills/using-git-worktrees/references/safety-verification.md`
- `skills/writing-plans/SKILL.md`

---

### Key Decisions

- **Checkpoint over status-line polling** — No API exists to read context usage from within skills. Checkpoint + SessionStart hook is fully automated without needing context percentage detection.
- **sdd-checkpoint- prefix** — Survives wave cleanup (`rm -f temp/<epic-prefix>*`) because the prefix differs from the epic ID prefix.
- **Always check, all event types** — Hook checks for checkpoints on startup/resume/compact/clear. Resume is harmless redundancy; the others are the real recovery cases.
- **Rewrite shell examples, not just document** — Permission pattern matching operates on raw command strings before shell parsing, so even quoted/commented examples can trigger. The only fix is to not emit those patterns.

### Files Changed (20)

**New Files (1):**
- `skills/subagent-driven-development/checkpoint-recovery.md`

**Modified (19):**
- `hooks/session-start.sh`
- `skills/subagent-driven-development/SKILL.md`
- `skills/subagent-driven-development/wave-orchestration.md`
- `skills/subagent-driven-development/metrics-tracking.md`
- `skills/subagent-driven-development/failure-recovery.md`
- `skills/subagent-driven-development/implementer-prompt.md`
- `skills/subagent-driven-development/spec-reviewer-prompt.md`
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md`
- `skills/subagent-driven-development/background-execution.md`
- `skills/subagent-driven-development/context-loading.md`
- `skills/subagent-driven-development/verification-and-evidence.md`
- `skills/subagent-driven-development/simplifier-dispatch-guidance.md`
- `skills/multi-review-aggregation/aggregator-prompt.md`
- `skills/epic-verifier/verifier-prompt.md`
- `skills/requesting-code-review/SKILL.md`
- `skills/finishing-a-development-branch/SKILL.md`
- `skills/finishing-a-development-branch/references/pre-merge-simplification.md`
- `skills/finishing-a-development-branch/references/worktree-cleanup.md`
- 5 additional reference files (beads, systematic-debugging, using-git-worktrees, writing-plans)

---

## v4.5.0 (2026-02-11) - Beads Fork

### Feature: Task Complexity Labels for Per-Task Model Selection

Complexity is now estimated at plan time, persisted as a beads label, and read at dispatch time to route each task to the appropriate model — spreading load across Opus and Sonnet quotas instead of using one model for everything.

**Problem:** All tasks in a wave used the same model (determined by budget tier). Simple config changes consumed Opus quota, while complex architectural tasks sometimes ran on Sonnet. No way to differentiate.

**Solution:** Three-level complexity system: `simple`, `standard`, `complex`. Estimated during planning based on file count and implementation steps, stored as `complexity:simple|standard|complex` beads labels, and read at dispatch time.

**Complexity heuristics:**

| Level | Label | Heuristic |
|-------|-------|-----------|
| simple | `complexity:simple` | ≤1 non-test file + ≤1 step. Config/wording changes, adding exports. |
| standard | `complexity:standard` | 2-3 non-test files + clear requirements. Most tasks. |
| complex | `complexity:complex` | 4+ files OR new patterns OR security-sensitive OR integration work. |

**Implementer model selection (complexity × tier):**

| Tier | simple | standard | complex |
|------|--------|----------|---------|
| max-20x | haiku | sonnet | opus |
| max-5x | haiku | sonnet | opus |
| pro/api | haiku | sonnet | sonnet |

Spec reviewers also scale: haiku for simple/standard, sonnet for complex. Code reviewers and verifiers use tier defaults (unchanged by complexity). Default if label missing: `standard`.

**End-to-end flow:**
1. `writing-plans` — planner adds `**Complexity:** simple|standard|complex` to each task
2. `plan2beads` — parses complexity line, creates task with `-l "complexity:..."` label
3. `subagent-driven-development` — reads label at dispatch, selects model from matrix

**Files Modified (8):**
- `commands/plan2beads.md` — parse `**Complexity:**` line, add label to `bd create`
- `skills/subagent-driven-development/SKILL.md` — per-complexity model matrices, label read at dispatch
- `skills/subagent-driven-development/background-execution.md` — model parameter from complexity
- `skills/subagent-driven-development/dispatch-and-conflict.md` — complexity label in dispatch
- `skills/subagent-driven-development/implementer-prompt.md` — compressed
- `skills/subagent-driven-development/spec-reviewer-prompt.md` — compressed
- `skills/writing-plans/SKILL.md` — `**Complexity:**` required in task template
- `skills/writing-plans/references/file-lists.md` — complexity estimation heuristics table

---

### Refactor: Compress 27 Files for AI Consumption (~30% Token Reduction)

Systematic compression of all skill, agent, and command files consumed exclusively by AI — removing explanatory prose, motivational paragraphs, redundant restatements, and decorative formatting while preserving all enforcement content verbatim.

**Problem:** Skills accumulated explanatory prose over iterations — "why this matters" paragraphs, redundant bold emphasis, decorative box-drawing characters, duplicate examples, and overview sections restating frontmatter descriptions. This bloated context consumption without improving agent behavior.

**Solution:** Applied a documented compression style guide across 27 files. All enforcement content preserved verbatim: Iron Laws, Red Flags, anti-rationalization tables, Precision Gates, EXTREMELY-IMPORTANT blocks, output format specifications, and reference file listings.

**What was compressed (SAFE):**
- "Why this matters" paragraphs — deleted (embedded rules extracted first)
- Markdown tables with 1-2 columns → `key: value` lists
- Motivational/rhetorical prose — deleted
- Repeated TaskCreate blocks → compact sequential notation
- Redundant bold/emphasis inside headings/code blocks — removed
- Box-drawing/decorative characters — deleted
- Overview sections restating frontmatter description — deleted
- Graphviz dot blocks restating textual rules — deleted
- Duplicate example dispatches — kept one, deleted rest

**What was NOT compressed (NEVER):**
- Anti-rationalization tables (excuse/reality pairs)
- Iron Law code blocks
- Red Flags sections
- TaskCreate/blockedBy dependency chains
- Precision gates / gate functions
- Common Failures tables
- Output format specifications (VERDICT blocks)
- EXTREMELY-IMPORTANT blocks

**Results:** 23 files changed, 512 insertions(+), 1,075 deletions(-). Net reduction of ~563 lines across the skill/agent/command corpus.

**Files Modified (23):**
- 2 agents: `code-reviewer.md`, `epic-verifier.md`
- 14 skills: `beads`, `brainstorming`, `dispatching-parallel-agents`, `epic-verifier`, `executing-plans`, `finishing-a-development-branch`, `multi-review-aggregation`, `receiving-code-review`, `requesting-code-review`, `rule-of-five`, `systematic-debugging`, `test-driven-development`, `using-git-worktrees`, `using-superpowers`, `verification-before-completion`, `writing-skills`
- 4 SDD peer files: `code-quality-reviewer-prompt.md`, `implementer-prompt.md`, `spec-reviewer-prompt.md`, `aggregator-prompt.md`
- 1 template: `skills/requesting-code-review/code-reviewer.md`
- 1 prompt: `skills/epic-verifier/verifier-prompt.md`

**New File (1):**
- `docs/compression-style-guide.md` — rules for future compression passes (40 lines)

---

### Fix: Remove Audit Logging from Quality Gate Hook

Removed `log_result()` function and all `.claude/quality-gate.log` writes from `task-completed.sh`. The audit logging wrote to `.claude/`, which is a protected directory that triggers permission prompts.

**Problem:** The TaskCompleted quality gate hook logged every gate result (ALLOWED/BLOCKED) to `.claude/quality-gate.log`. Since `.claude/` is a protected directory, this could trigger permission prompts in some configurations.

**Solution:** Removed all audit logging. The hook still blocks task completion without evidence (exit code 2 with stderr message) — the enforcement mechanism is unchanged. Gate decisions are visible in the conversation transcript, making a separate log redundant.

**Files Modified (2):**
- `hooks/task-completed.sh` — removed `log_result()`, `LOG_DIR`, `LOG_FILE`, and all log writes (-18 lines)
- `tests/verification/test-quality-gate-hook.sh` — removed audit log test, renumbered, fixed Test 6 subject

---

### Key Decisions

- **Complexity at plan time, not dispatch time** — Planners have full context about task scope. Dispatch-time estimation would add latency and require reading every task's full description.
- **Three levels, not continuous** — simple/standard/complex maps cleanly to haiku/sonnet/opus. More granularity would complicate the matrix without improving routing.
- **Compression preserves enforcement** — The distinction between "safe to compress" and "never compress" ensures agent behavior doesn't regress while reducing token cost.
- **Remove logging over fixing path** — The quality gate hook's primary value is blocking (exit code 2), not audit logging. Conversation transcripts already capture gate decisions.

### Files Changed (33)

**New Files (1):**
- `docs/compression-style-guide.md`

**Modified (32):**
- `commands/plan2beads.md` — complexity parsing + compression
- `skills/subagent-driven-development/SKILL.md` — complexity model matrices + compression
- `skills/subagent-driven-development/background-execution.md` — complexity model parameter
- `skills/subagent-driven-development/dispatch-and-conflict.md` — complexity in dispatch
- `skills/subagent-driven-development/implementer-prompt.md` — compression
- `skills/subagent-driven-development/spec-reviewer-prompt.md` — compression
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — compression
- `skills/writing-plans/SKILL.md` — complexity in task template + compression
- `skills/writing-plans/references/file-lists.md` — complexity heuristics
- `skills/multi-review-aggregation/aggregator-prompt.md` — compression
- `skills/epic-verifier/verifier-prompt.md` — compression
- `agents/code-reviewer.md` — compression
- `agents/epic-verifier.md` — compression
- `skills/beads/SKILL.md` — compression
- `skills/brainstorming/SKILL.md` — compression
- `skills/dispatching-parallel-agents/SKILL.md` — compression
- `skills/epic-verifier/SKILL.md` — compression
- `skills/executing-plans/SKILL.md` — compression
- `skills/finishing-a-development-branch/SKILL.md` — compression
- `skills/multi-review-aggregation/SKILL.md` — compression
- `skills/receiving-code-review/SKILL.md` — compression
- `skills/requesting-code-review/SKILL.md` — compression
- `skills/requesting-code-review/code-reviewer.md` — compression
- `skills/rule-of-five/SKILL.md` — compression
- `skills/systematic-debugging/SKILL.md` — compression
- `skills/test-driven-development/SKILL.md` — compression
- `skills/using-git-worktrees/SKILL.md` — compression
- `skills/using-superpowers/SKILL.md` — compression
- `skills/verification-before-completion/SKILL.md` — compression
- `skills/writing-skills/SKILL.md` — compression
- `hooks/task-completed.sh` — remove audit logging
- `tests/verification/test-quality-gate-hook.sh` — update for removed audit log

---

## v4.4.1 (2026-02-10) - Beads Fork

### Fix: Unique Temp Filenames in plan2beads

Fixed permission prompt issue when running plan2beads multiple times in the same session.

**Problem:** plan2beads reused `temp/epic-desc.md` and `temp/task-desc.md` for every run. On subsequent runs, the Write tool triggered overwrite confirmation prompts because the files already existed.

**Solution:** Each file now uses a unique name derived from its content:
- Epic description: `temp/{title-slug}-epic.md` (e.g., `temp/authentication-system-epic.md`)
- Task descriptions: `temp/{epic_id}-task-{n}.md` (e.g., `temp/hub-abc-task-3.md`)
- Verification task: `temp/{epic_id}-verification.md`

No files are reused or overwritten across runs.

**Files Modified (1):**
- `commands/plan2beads.md` — unique temp filenames, updated examples and documentation

---

### Fix: Eliminate Permission Prompts from File Operations

Systematic elimination of file operations that trigger Claude Code permission prompts in SDD workflows.

**Problems fixed:**
1. `mkdir -p temp` triggered permission prompts on every plan2beads/SDD run (7 locations across 6 files)
2. Writing to `.claude/` directory triggered permission prompts (protected directory)
3. `temp/file-locks.json` overwrite between waves triggered Write tool confirmation prompts

**Solutions:**
- Removed all `mkdir -p temp` instructions — `temp/` already exists, agents told not to create it
- Moved `file-modifications.log` from `.claude/` to `temp/`
- **Replaced file-locks.json entirely** with `{wave_file_map}` prompt template slot — the orchestrator serializes a markdown table of all agents' file assignments directly into each implementer's dispatch prompt. Eliminates all file I/O for lock management, all cleanup at epic end, and all permission prompt risks.

**Wave file map example (embedded in implementer prompt):**
```
| File | Owner | Action |
|------|-------|--------|
| src/auth.ts | hub-abc.3 | Modify |
| src/jwt.ts | hub-abc.2 | Create |
```

**Files Modified (12):**
- `skills/subagent-driven-development/SKILL.md` — remove file-locks writing/cleanup, add `{wave_file_map}` to template fields
- `skills/subagent-driven-development/implementer-prompt.md` — replace advisory lock file section with Wave File Map section
- `skills/subagent-driven-development/dispatch-and-conflict.md` — replace file write step with wave map serialization
- `skills/subagent-driven-development/wave-orchestration.md` — replace `write_file_locks()` with `build_wave_file_map()`
- `skills/subagent-driven-development/example-workflow.md` — remove file-locks write and cleanup lines
- `skills/subagent-driven-development/metrics-tracking.md` — remove file-locks cleanup section
- `skills/subagent-driven-development/context-loading.md` — add `{wave_file_map}` to orchestrator fields table
- `skills/epic-verifier/verifier-prompt.md` — remove mkdir instruction
- `commands/plan2beads.md` — temp dir instruction
- `hooks/log-file-modification.sh` — moved log to `temp/`
- `SUPERPOWERS-BD-COMPREHENSIVE-IMPROVEMENTS.md` — update #15 description
- `docs/IMPROVEMENTS-ARCHIVE.md` — update #15 references

---

## v4.4.0 (2026-02-10) - Beads Fork

### Major Feature: Beads-Mediated Stateless Sub-Agents

Architectural shift: sub-agents now self-read context from beads and persist reports to beads comments, instead of receiving pasted context and returning reports in their final message. Reduces orchestrator context consumption by ~450-750 lines per wave.

**Problem:** The orchestrator pasted full task requirements, epic context, Key Decisions, wave conventions, and prior reports into every sub-agent dispatch prompt. For a 3-task wave with spec + code review, this consumed 1,500+ lines of orchestrator context. In 5+ wave epics, the orchestrator exhausted its context window.

**Solution:** Sub-agents are given only small, safety-critical fields in their dispatch prompt (issue ID, epic ID, file ownership list, SHAs). They self-read everything else from beads:

```bash
bd show <issue-id>              # Task requirements, files, steps
bd show <epic-id> | head -30    # Epic goal and Key Decisions
bd comments <epic-id> --json    # Wave conventions ([WAVE-SUMMARY] entries)
bd comments <issue-id> --json   # Prior reports ([IMPL-REPORT], [SPEC-REVIEW])
```

**Report persistence:** Sub-agents write full reports to beads comments with machine-parseable tags, then return only a minimal structured verdict:

| Tag | Written by | Content |
|-----|-----------|---------|
| `[IMPL-REPORT]` | Implementer | Implementation evidence, files changed, test results |
| `[SPEC-REVIEW]` | Spec reviewer | Spec compliance findings |
| `[CODE-REVIEW-N/M]` | Code reviewer N | Full code review report |
| `[CODE-REVIEW-AGG]` | Aggregator | Aggregated multi-review report |
| `[EPIC-VERIFICATION]` | Epic verifier | Engineering checklist + rule-of-five findings |
| `[WAVE-SUMMARY]` | Orchestrator | Wave completion summary with conventions |

**Verdict format (all sub-agents):**
```
VERDICT: PASS|FAIL|APPROVE|REJECT|WITH_FIXES
[role-specific metrics]
REPORT_PERSISTED: YES|NO
```

The orchestrator reads verdicts to make routing decisions. Full reports are persisted in beads for audit trails and downstream sub-agents.

**Files Modified (7):**
- `skills/subagent-driven-development/SKILL.md` — self-read orchestration, `mkdir -p temp`, compaction safety net
- `skills/subagent-driven-development/implementer-prompt.md` — self-read + beads report + verdict format
- `skills/subagent-driven-development/spec-reviewer-prompt.md` — self-read + beads report + verdict format
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — self-read + beads report + verdict format
- `skills/subagent-driven-development/context-loading.md` — rewritten for self-read pattern
- `skills/multi-review-aggregation/aggregator-prompt.md` — self-read + beads report + verdict format
- `skills/epic-verifier/verifier-prompt.md` — self-read + beads report + verdict format

---

### Feature: Code Reviewer Self-Read

Code quality reviewers now read the review methodology from disk instead of receiving it pasted in the prompt. The orchestrator resolves the path once per wave and passes it as `{code_reviewer_path}`:

```python
code_reviewer_path = Glob("**/requesting-code-review/code-reviewer.md")[0]
```

The sub-agent reads the 119-line methodology file directly, eliminating another source of orchestrator context consumption.

---

### Feature: Compaction Safety Net

For large epics (8+ waves), context may grow despite beads-mediated stateless waves. Added environment variable override:

```bash
export CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=70
```

Triggers compaction at 70% context usage instead of the default 95%, providing a buffer.

---

### Fix: Rule-of-Five Quality Audit

Applied rule-of-five review across all 16 qualifying files (>50 lines changed), finding and fixing 15 issues:

| Fix | Files Affected |
|-----|----------------|
| `{N}` → `{wave_number}` placeholder mismatch | implementer-prompt, spec-reviewer-prompt, code-quality-reviewer-prompt |
| Invalid hex SHA in example (`e4f5g6h` → `e4f5a6d`) | verifier-prompt |
| Stale cross-references to removed template slots | context-loading, SDD SKILL.md |
| Ambiguous `[issue-id]` → explicit `{issue_id}` placeholders | All 4 prompt templates |
| Redundant "Additional Context" / "Before You Begin" sections | implementer-prompt |
| Missing `temp/` directory creation step | SDD SKILL.md |
| Condensed verbose example in verifier prompt | verifier-prompt |

---

### Key Decisions

- **Self-read over pasted context** — Sub-agents have fresh context windows. Shifting reads to them costs ~2s per `bd show` but saves 450-750 lines of orchestrator context per wave.
- **Structured tags over free-form** — `[IMPL-REPORT]`, `[SPEC-REVIEW]` etc. enable downstream sub-agents to find prior reports reliably via `bd comments --json`.
- **Verdict-only final messages** — Orchestrator needs routing decisions (PASS/FAIL), not full reports. Full reports live in beads for audit and downstream consumption.
- **Path resolution once per wave** — `Glob("**/code-reviewer.md")[0]` runs once, result passed to all code reviewers in the wave.

### Files Changed (7)

**Modified:**
- `skills/subagent-driven-development/SKILL.md` — self-read pattern, temp dir, compaction override, placeholder fixes, step renumbering
- `skills/subagent-driven-development/implementer-prompt.md` — self-read + beads persistence + verdict
- `skills/subagent-driven-development/spec-reviewer-prompt.md` — self-read + beads persistence + verdict
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — self-read + beads persistence + verdict
- `skills/subagent-driven-development/context-loading.md` — rewritten for self-read pattern
- `skills/multi-review-aggregation/aggregator-prompt.md` — self-read + beads persistence + verdict
- `skills/epic-verifier/verifier-prompt.md` — self-read + beads persistence + verdict + condensed example

---

## v4.3.0 (2026-02-10) - Beads Fork

### Major Feature: 3-Tier Progressive Disclosure

Restructured all 14 oversized skills from monolithic SKILL.md files into a 3-tier architecture: frontmatter (always loaded) → action guide (loaded on trigger) → reference files (loaded on demand). Reduces per-trigger token cost by ~67% while preserving all content.

**Problem:** Every skill invocation loaded the full SKILL.md into context — 400-1100 lines of examples, troubleshooting, rationale, and edge cases that agents only need occasionally. This consumed orchestrator context budget, especially in SDD workflows dispatching multiple skills per wave.

**Solution:** Extract detailed content to `references/` directories. SKILL.md retains only what agents need on every invocation: core rules, process steps, key tables, and a reference table telling agents when to load each extracted file.

**Skills restructured (14):**

| Skill | Before | After | Reduction | Reference Files |
|-------|--------|-------|-----------|-----------------|
| subagent-driven-development | 1,129 | 99 | 91% | 9 peer files |
| writing-skills | 726 | 137 | 81% | 9 |
| beads | 431 | 139 | 68% | 8 |
| test-driven-development | 414 | 126 | 70% | 6 |
| writing-plans | 361 | 143 | 60% | 6 |
| finishing-a-development-branch | 356 | 120 | 66% | 7 |
| systematic-debugging | 329 | 129 | 61% | 10 |
| verification-before-completion | 300 | 129 | 57% | 6 |
| using-git-worktrees | 255 | 86 | 66% | 5 |
| receiving-code-review | 253 | 122 | 52% | 5 |
| multi-review-aggregation | 212 | 124 | 42% | 4 |
| executing-plans | 208 | 106 | 49% | 5 |
| epic-verifier | 182 | 116 | 36% | 4 |
| dispatching-parallel-agents | 181 | 120 | 34% | 3 |
| rule-of-five | 175 | 114 | 35% | 3 |
| **Total** | **5,512** | **1,810** | **67%** | **90** |

**What stays in SKILL.md:**
- Iron Laws, Guards, core enforcement rules (verbatim)
- Process steps (condensed — task names + 1-line descriptions)
- Key tables (command references, pass tables, common mistakes)
- Reference table at bottom (tells agents when to load each file)

**What moves to references/:**
- Full TaskCreate blocks with descriptions
- Detailed examples and annotated workflows
- Troubleshooting guides and edge cases
- Rationale, research citations, and historical context
- Real-world impact stats

**Peer files preserved:** Dispatch templates (`aggregator-prompt.md`, `verifier-prompt.md`, `implementer-prompt.md`, etc.) remain as peer files — they are actively used, not reference material.

**All skills pass `npx claude-skills-cli validate --lenient` and are ≤150 lines.**

---

### Feature: Context Consumption Reduction

Three fixes to prevent orchestrator context exhaustion during SDD workflows.

**Problem:** In production SDD runs, the orchestrator would exhaust its context window before completing wave processing — unable to run reviews, close tasks, or post summaries.

**Concise output directives** (all agents):
- Added "final message must contain ONLY the structured report" to implementer, spec reviewer, code quality reviewer, code-reviewer agent, epic-verifier agent, and aggregator prompts
- Prevents verbose agent output from consuming orchestrator context

**Trivial change threshold:**
- Changes ≤10 diff lines override multi-review to single reviewer regardless of budget tier
- 3 code reviewers for a 1-line change is wasteful and blows context

**Wave size cap:**
- Capped at 3 tasks per wave (was unlimited)
- With 5+ parallel agents, orchestrator ran out of context before processing results
- Excess ready tasks defer to next wave using existing file conflict deferral mechanism

**Files Modified (8):**
- `agents/code-reviewer.md` — concise output directive
- `agents/epic-verifier.md` — concise output directive
- `skills/epic-verifier/verifier-prompt.md` — concise output directive
- `skills/multi-review-aggregation/aggregator-prompt.md` — concise output directive
- `skills/subagent-driven-development/SKILL.md` — wave cap + trivial threshold
- `skills/subagent-driven-development/implementer-prompt.md` — concise output directive
- `skills/subagent-driven-development/spec-reviewer-prompt.md` — concise output directive
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — concise output directive

---

### Fix: SDD Conflict Task Triggering Quality Gate

The file conflict check task was named "Verify no file conflicts in wave N" which matched the TaskCompleted hook's verify/verification pattern, causing it to demand evidence markers for what is a logistics task. Renamed to "Check file conflicts for wave N" to avoid the false trigger.

**Files Modified (1):**
- `skills/subagent-driven-development/SKILL.md`

---

### Key Decisions

- **3-tier over 2-tier** — Reference files (tier 3) are cheaper than keeping everything in SKILL.md. Agents load them only when the specific situation arises.
- **No content loss** — Every line from the original exists in either SKILL.md or a reference file. This is restructuring, not rewriting.
- **Peer files vs reference files** — Dispatch templates (prompts used in Task tool calls) stay as peer files. Reference files are for on-demand reading only.
- **≤150 line budget** — Proven sweet spot: enough for core rules + process + tables, small enough to leave context for agent work.
- **Wave cap at 3** — Empirically determined from production runs where 5-agent waves exhausted context.

### Files Changed

**New Files (90 reference files across 14 skills):**
- `skills/beads/references/` — 8 files
- `skills/using-git-worktrees/references/` — 5 files
- `skills/receiving-code-review/references/` — 5 files
- `skills/multi-review-aggregation/references/` — 4 files
- `skills/executing-plans/references/` — 5 files
- `skills/epic-verifier/references/` — 4 files
- `skills/dispatching-parallel-agents/references/` — 3 files
- `skills/rule-of-five/references/` — 3 files
- `skills/writing-skills/references/` — 9 files
- `skills/test-driven-development/references/` — 6 files
- `skills/writing-plans/references/` — 6 files
- `skills/finishing-a-development-branch/references/` — 7 files
- `skills/systematic-debugging/references/` — 10 files
- `skills/verification-before-completion/references/` — 6 files
- `skills/subagent-driven-development/` — 9 peer reference files

**Modified (22):**
- 14 `skills/*/SKILL.md` files — restructured with 3-tier progressive disclosure
- `agents/code-reviewer.md` — concise output directive
- `agents/epic-verifier.md` — concise output directive
- `skills/epic-verifier/verifier-prompt.md` — concise output directive
- `skills/multi-review-aggregation/aggregator-prompt.md` — concise output directive
- `skills/subagent-driven-development/implementer-prompt.md` — concise output directive
- `skills/subagent-driven-development/spec-reviewer-prompt.md` — concise output directive
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — concise output directive
- `skills/subagent-driven-development/SKILL.md` — wave cap, trivial threshold, conflict task rename

---

## v4.2.0 (2026-02-09) - Beads Fork

### Major Feature: Code Reviewer Rewrite

Complete rewrite of the code-reviewer agent from aspirational ("review for best practices") to procedural methodology with precision gates and mandatory evidence.

**Problem:** The reviewer produced surface-level observations—flagging style preferences while missing real bugs. The prompt was aspirational, the architecture was fragmented across 3 files with inconsistent severity labels, and there was no verification that findings met a quality bar.

**Solution:** Procedural 7-step methodology with precision gate and evidence protocol.

**New Review Methodology:**
1. Run `git diff` and catalog changed files
2. Read each changed file in full (not just diff hunks)
3. Extract requirements from task spec
4. Trace data flow through changed paths
5. Hunt for missing error handling, unchecked returns, race conditions
6. Verify test coverage of changed paths
7. Compile findings with mandatory evidence sections

**Precision Gate:** No finding emitted without a violated requirement, concrete failing path, or missing test scenario. Eliminates speculative "what if" noise.

**Evidence Protocol (mandatory 5-section output):**
- Changed Files Manifest — what was reviewed
- Requirement Mapping — spec item → implementation location
- Uncovered Paths — code paths lacking test coverage
- Not Checked — areas excluded from review (blocks "Yes" verdict if core/security)
- Findings — with file:line, severity, and violation evidence

**Architecture Unification:**
- Template (`skills/requesting-code-review/code-reviewer.md`) is single source of truth
- Agent body (`agents/code-reviewer.md`) kept in sync via automated parity test
- `test-reviewer-prompt-parity.sh` fails CI if agent diverges from template

**Plugin Update Propagation:**
- `link-plugin-components.sh` now uses source-hash sidecar tracking
- Updates propagate automatically when source changes
- Orphan pruning removes stale copies when source deleted or hooks removed

**Files Changed (8):**
- `agents/code-reviewer.md` — full rewrite with disallowedTools
- `skills/requesting-code-review/code-reviewer.md` — full rewrite
- `skills/requesting-code-review/SKILL.md` — updated docs
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — aligned with new structure
- `hooks/link-plugin-components.sh` — hash tracking + orphan pruning (+91 lines)
- `tests/claude-code/test-reviewer-prompt-parity.sh` — new automated drift test
- `tests/verification/test-link-plugin-components.sh` — hash/prune test coverage
- `docs/plans/code-reviewer-rewrite.md` — planning document

---

### Major Feature: Multi-Review Aggregation

New skill dispatching N independent code reviewers in parallel, then aggregating findings for higher recall.

**Problem:** Single code reviews miss rare bugs. Research (SWR-Bench, arXiv 2509.01494) shows N=3 independent reviews achieve 43.67% F1 improvement and 118% recall boost over single reviews.

**Solution:** `multi-review-aggregation` skill with parallel dispatch, deduplication, and severity voting.

**Algorithm:**
- Dispatch N independent reviewers (each unaware of others)
- Deduplicate: same file + lines within 5 + same category = one finding
- Severity voting: unanimous → keep severity; disagreement → highest; lone finding → downgrade 1 level (except security/data-loss)
- Fast path: if all N approve with 0 Critical/Important, skip aggregation
- Verdict: "Yes" only if 0 Critical AND 0 Important AND majority approved

**N by Budget Tier:**

| Tier | N | Rationale |
|------|---|-----------|
| max-20x | 3 | Quality priority |
| max-5x | 3 | Quality priority |
| pro/api | 1 | Budget priority |

**Files Added (2):**
- `skills/multi-review-aggregation/SKILL.md` — 212-line skill with algorithm and cost analysis
- `skills/multi-review-aggregation/aggregator-prompt.md` — haiku-based aggregation template

**Files Modified (3):**
- `skills/subagent-driven-development/SKILL.md` — N=3 dispatch pattern
- `skills/requesting-code-review/SKILL.md` — multi-review guidance for manual use
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — reviewer independence instruction

---

### Feature: Linter Guards via PostToolUse Hooks

Automated linting on every Write/Edit operation, blocking syntax errors before they cascade.

**Problem:** Code writes could introduce syntax errors or invalid config files. In parallel subagent workflows, one bad write cascades into multiple failures.

**Solution:** PostToolUse hook `run-linter.sh` runs after every Write|Edit:
- **shellcheck** for `.sh` files
- **jq** validation for `.json` files
- **lizard** for cyclomatic complexity (CC>15 blocks, CC>10 warns) — Python, JS, Go, Java, C/C++, Ruby, Swift, Rust
- **cognitive-complexity-ts** for `.ts`/`.tsx` files (>25 blocks, >15 warns) — preferred over lizard for TypeScript
- Exit code 2 blocks the operation; stderr surfaces to Claude for self-correction
- Graceful degradation with install hints if tools missing

**Two-layer coverage:**
- Main thread: `hooks/hooks.json` PostToolUse matcher
- Subagents: code-reviewer agent frontmatter (copied to `.claude/` by link-plugin-components)

**Files Added (1):**
- `hooks/run-linter.sh` — linter dispatcher with shellcheck, jq, lizard, and ccts-json integration

**Files Modified (4):**
- `hooks/hooks.json` — PostToolUse matcher for Write|Edit
- `agents/code-reviewer.md` — run-linter.sh in agent PostToolUse hooks
- `README.md` — lizard and ccts install docs
- `tests/verification/test-linter-hook.sh` — 529-line test suite

---

### Feature: TaskCompleted Quality Gate Hook

Blocks task completion without evidence in interactive mode.

**Problem:** Tasks could be marked complete without proof of what was done, making audits impossible and enabling rubber-stamp approvals.

**Solution:** `task-completed.sh` hook runs on every TaskUpdate to `completed`:
- **Check 1 (Verification tasks):** Blocks unless description contains evidence markers (test output, exit codes, confirmations)
- **Check 2 (Implementation tasks):** Blocks unless description contains commit hash, files changed, or test results
- Exit code 2 rejects the completion; stderr tells Claude what's missing

**Constraint:** Interactive mode only (V2 Experiment A confirmed TaskCompleted hooks don't fire in headless `claude -p` mode). Headless gets prompt-based evidence templates as soft enforcement.

**Files Added (2):**
- `hooks/task-completed.sh` — 109-line quality gate
- `tests/verification/test-quality-gate-hook.sh` — 153-line test suite

---

### Feature: Completion Evidence Before Closing

Three-layer enforcement ensuring every closed issue has an audit trail.

**Problem:** Beads issues closed without evidence of what was done, breaking audit trails across sessions.

**Solution:**
1. **TaskCompleted hook** — blocks native task completion without evidence (interactive mode)
2. **Implementer report template** — structured `### Evidence` section in implementer-prompt ensures evidence generation in all modes
3. **`bd close --reason`** — persists evidence in beads for cross-session audit

**Files Modified (3):**
- `hooks/task-completed.sh` — evidence check for implementation tasks
- `skills/subagent-driven-development/SKILL.md` — evidence extraction pattern, `bd close --reason`
- `skills/subagent-driven-development/implementer-prompt.md` — `### Evidence` output section

---

### Feature: Advisory File Ownership

Prevents parallel implementers from unknowingly modifying the same files.

**Problem:** In wave-based parallel execution, multiple implementers could modify the same files, causing merge conflicts.

**Solution:** *(v4.4.1 superseded file-based approach with prompt-embedded wave file map — see v4.4.1 release notes.)*

Originally generated `temp/<epic>-wave-<N>-file-locks.json` at wave start. Now the orchestrator serializes a `{wave_file_map}` markdown table directly into each implementer's dispatch prompt, eliminating all file I/O.

**Files Modified (2):**
- `skills/subagent-driven-development/SKILL.md` — wave file map at dispatch
- `skills/subagent-driven-development/implementer-prompt.md` — Wave File Map section in prompt template

---

### Feature: PostToolUse Audit Logging with Plugin Workaround

Audit logging for file modifications during code review, with workaround for Claude Code issue #17688.

**Problem:** Plugin frontmatter hooks never fire (Claude Code #17688 — agent loader skips hook parsing). PostToolUse hooks were needed for audit logging on code-reviewer subagent.

**Solution:** Two-part workaround:
1. Add PostToolUse hooks to agent frontmatter (Write|Edit → `log-file-modification.sh`)
2. `link-plugin-components.sh` copies hooked components from plugin directory to `.claude/` on SessionStart (project-local hooks DO fire)

**Files Added (2):**
- `hooks/log-file-modification.sh` — appends to `file-modifications.log`
- `hooks/link-plugin-components.sh` — 265-line plugin-to-project copier with hash tracking

**Files Modified (2):**
- `agents/code-reviewer.md` — PostToolUse hooks for audit and linting
- `hooks/hooks.json` — SessionStart hook for link-plugin-components

---

### Feature: Cost Metrics Tracking in SDD

Per-task, per-wave, and per-epic token cost visibility during subagent execution.

**Problem:** No visibility into token costs during epic execution. Users couldn't make informed budget decisions mid-epic.

**Solution:** Capture `<usage>` block from every Task tool call. Track at three levels:
- **Per-task** — keyed by `{issue_id}.{role}` (e.g., `hub-abc.3.impl`, `hub-abc.3.code.2`)
- **Per-wave** — sum tokens/tool uses, max duration (parallel wall clock)
- **Epic accumulator** — running totals across all waves

Displayed in wave summary comments and epic completion report. Uses blended $9/M rate for real-time estimates.

**Files Modified (1):**
- `skills/subagent-driven-development/SKILL.md` — 125 lines of metrics tracking documentation

---

### Feature: Code Simplifier Integration

Dispatch code-simplifier agent at 4 workflow insertion points to combat accumulated cruft.

**Problem:** Code accumulates redundant abstractions, inconsistent naming, and unnecessary complexity over time. No systematic simplification pass existed.

**Solution:** Dispatch `code-simplifier:code-simplifier` at 4 points:
1. **TDD REFACTOR** (conditional) — if implementation >50 lines or CC>10
2. **SDD post-wave** (conditional) — after 2+ tasks close, check cross-file consistency (skip pro/api tier)
3. **Pre-merge** (mandatory) — in finishing-a-development-branch Step 1.5
4. **Receiving code review** (guidance) — manual option for complex changes

All runs are test-gated: apply changes, run tests, commit if pass, revert if fail.

**Files Added (1):**
- `skills/subagent-driven-development/simplifier-dispatch-guidance.md` — 89-line reference doc

**Files Modified (4):**
- `skills/subagent-driven-development/SKILL.md` — post-wave simplification section
- `skills/finishing-a-development-branch/SKILL.md` — Step 1.5 pre-merge simplification
- `skills/test-driven-development/SKILL.md` — conditional simplification in REFACTOR phase
- `skills/receiving-code-review/SKILL.md` — manual simplification guidance

---

### Feature: Epic Completion Strategy

User declares completion strategy once during planning; finishing skill executes automatically.

**Problem:** `finishing-a-development-branch` prompted users interactively every time, even in automated SDD workflows. Users reported "it keeps asking what to do."

**Solution:** `plan2beads` now asks the user how the epic should complete and stores the answer as a `completion:*` beads label. `finishing-a-development-branch` reads it and auto-executes.

**Strategies:** `commit-only`, `push`, `push-pr`, `merge-local`

Also fixed prompt stampede where the skill activated after every subagent task completion instead of once at epic end. Four-layer guard: skill description tightening, subagent guard section, orchestrator warning, implementer prohibition.

**Files Modified (3):**
- `commands/plan2beads.md` — completion strategy prompt and label creation
- `skills/finishing-a-development-branch/SKILL.md` — guard section (Step 0) + auto-execution (Step 3 Auto)
- `skills/subagent-driven-development/SKILL.md` — warning before COMPLETE transition

---

### Other Changes

**Agent memory (#38):**
- Added `memory: project` to code-reviewer and epic-verifier agents, enabling persistent memory across sessions

**Agent limits (#45):**
- Added `maxTurns: 25` to code-reviewer, `maxTurns: 40` to epic-verifier (prevents infinite loops)
- Added `disallowedTools: [Write, Edit, NotebookEdit]` to epic-verifier (reviewers don't modify code)
- Added YAML frontmatter to plan2beads command
- Added Component Frontmatter Reference section to writing-skills guide

**Beads fix:**
- Use semicolons instead of `\n` for acceptance criteria separators (shell quoting issue)

**Documentation:**
- Bumped improvements doc to v6.4
- Updated CLAUDE.md with hook documentation

### Key Decisions

- **Procedural over aspirational** — reviewer prompt says "Run git diff" not "Review for patterns"
- **Two-layer enforcement** — interactive hooks for hard gates + prompt-based templates for universal coverage (headless included)
- **Advisory file ownership** — prompt-based locks, not hard enforcement. Proven at scale by Anthropic C compiler project
- **N=3 reviews by budget tier** — max-20x/max-5x get quality, pro/api gets single review
- **Hash-based propagation** — source hash sidecar detects when plugin components change, enabling automatic updates to `.claude/` copies
- **Plugin workaround is temporary** — `link-plugin-components.sh` should be removed when Claude Code #17688 is fixed

### Improvement Items Closed (11)

#5, #6, #14, #15, #25, #38, #41, #42, #45, #46, #47

### Files Changed (31)

**New Files (11):**
- `hooks/task-completed.sh`
- `hooks/link-plugin-components.sh`
- `hooks/log-file-modification.sh`
- `hooks/run-linter.sh`
- `skills/multi-review-aggregation/SKILL.md`
- `skills/multi-review-aggregation/aggregator-prompt.md`
- `skills/subagent-driven-development/simplifier-dispatch-guidance.md`
- `tests/verification/test-link-plugin-components.sh`
- `tests/verification/test-linter-hook.sh`
- `tests/verification/test-quality-gate-hook.sh`
- `tests/claude-code/test-reviewer-prompt-parity.sh`
- `docs/plans/code-reviewer-rewrite.md`

**Modified (19):**
- `agents/code-reviewer.md` — full rewrite
- `agents/epic-verifier.md` — memory, maxTurns, disallowedTools
- `AGENTS.md` — workaround documentation
- `CLAUDE.md` — hook documentation
- `README.md` — tool install docs
- `hooks/hooks.json` — 3 new hook entries
- `commands/plan2beads.md` — completion strategy, frontmatter
- `skills/subagent-driven-development/SKILL.md` — metrics, file locks, evidence, simplifier, multi-review (+352 lines)
- `skills/subagent-driven-development/implementer-prompt.md` — evidence, locks, workflow guard
- `skills/subagent-driven-development/code-quality-reviewer-prompt.md` — reviewer independence, new structure
- `skills/finishing-a-development-branch/SKILL.md` — guard, auto-execution, simplifier (+88 lines)
- `skills/requesting-code-review/SKILL.md` — multi-review, updated docs
- `skills/requesting-code-review/code-reviewer.md` — full rewrite
- `skills/test-driven-development/SKILL.md` — simplifier in REFACTOR
- `skills/receiving-code-review/SKILL.md` — simplifier guidance
- `skills/writing-skills/SKILL.md` — frontmatter reference
- `SUPERPOWERS-BD-COMPREHENSIVE-IMPROVEMENTS.md` — v6.4 updates
- `docs/IMPROVEMENTS-ARCHIVE.md` — archive updates
- `tests/claude-code/run-skill-tests.sh` — parity test wired in

---

## v4.1.2 (2026-01-31) - Beads Fork

### Feature: Visual Verification for Frontend Code

Automatic browser-based verification for frontend changes, integrated with the gap closure loop.

**Problem:** Verification relied on build/test passing, but frontend bugs often only surface when rendered in a browser. "Build passes" and "tests pass" don't prove the UI actually renders correctly.

**Solution:** Added visual verification step to `verification-before-completion` that automatically runs when frontend files are modified and browser tools are available.

**Automatic Triggering (all conditions required):**
- Browser tools available (`superpowers-chrome` or Playwright MCP)
- Frontend files changed (see patterns below)
- Dev server running (ports: 3000, 5173, 4200, 8080)

**Frontend File Patterns:**
- Extensions: `*.tsx`, `*.jsx`, `*.vue`, `*.svelte`, `*.css`, `*.scss`, `*.module.css`
- Directories: `components/`, `pages/`, `app/`, `views/`, `layouts/`, `hooks/`, `styles/`, `theme/`
- Config: `tailwind.config.*`, `postcss.config.*`
- Excludes: Test files (`*.test.*`, `*.spec.*`), backend (`api/`, `server/`, `db/`)

**Smoke Test Procedure:**
1. Infer URL from changed files (page routes → path, components → trace to page, fallback → `/`)
2. Navigate to dev server
3. Check console for exceptions or React errors (fail if found)
4. Verify elements render (page not blank, no error boundaries)
5. Capture screenshot as evidence (save to `temp/`)

**Failure Handling:**
Visual verification failures trigger the same gap closure loop as other verifications—create fix task, re-verify, max 3 attempts, then escalate.

**Files Modified:**
- `skills/verification-before-completion/SKILL.md` - Visual Verification section, Common Failures table, Key Patterns example

---

## v4.1.1 (2026-01-31) - Beads Fork

### Feature: Gap Closure Loop

Automated verification retry mechanism that creates fix tasks and re-verifies up to 3 times before escalating to human.

**Problem:** When verification failed, agents would just report failure. Manual intervention was required to create fix tasks and re-verify.

**Solution:** Added gap closure loop to `verification-before-completion` skill that automatically:
1. Creates a "Fix: [failure]" task when verification fails
2. Creates a blocked "Re-verify" task
3. Loops up to 3 attempts
4. Escalates to human with full failure history after 3 failures

**Files Modified:**
- `skills/verification-before-completion/SKILL.md` - Gap Closure Loop section, attempt tracking metadata, Gap Closure Enforcement protocol
- `skills/verification-before-completion/SKILL.test.md` (NEW) - 4 manual test cases for gap closure behavior

---

### Feature: Context Loading for Implementers

Rich context injection so implementers understand "why" they're building something and what conventions previous waves established.

**Problem:** Implementers received task specs but lacked broader context—epic goals, key architectural decisions, and patterns established by earlier waves.

**Solution:** Added context loading instructions to SDD and context slots to implementer prompt template.

**New template slots in `implementer-prompt.md`:**
- `[EPIC_GOAL]` - One sentence describing what the epic achieves
- `[KEY_DECISIONS]` - 3-5 architectural decisions with rationale
- `[TASK_PURPOSE]` - How this task contributes to the epic goal
- `[WAVE_CONVENTIONS]` - Patterns and conventions from previous wave summaries

**Context extraction using bd CLI:**
```bash
# Epic context
bd show <epic-id>  # Extract goal and Key Decisions section

# Wave conventions
bd comments <epic-id> --json | jq -r '
  .[] | select(.text | contains("Wave")) | .text
' | tail -3
```

**Files Modified:**
- `skills/subagent-driven-development/SKILL.md` - Context Loading section, Verification Gap Closure integration, PENDING_HUMAN state in state machine
- `skills/subagent-driven-development/implementer-prompt.md` - Epic Context and Established Conventions slots
- `skills/subagent-driven-development/SKILL.test.md` (NEW) - 4 manual test cases for context loading behavior

---

### Key Decisions

- **Gap Closure in verification-before-completion** — Centralizes retry logic in one skill rather than duplicating across SDD, executing-plans, etc.
- **Context extraction via bd CLI** — Uses existing `bd show` and `bd comments` rather than parsing JSONL directly
- **Max 3 retry attempts** — Balances automated recovery against infinite loops
- **Wave conventions in epic comments** — Reuses existing wave summary pattern for convention propagation

### Files Changed (5)

**Modified (3):**
- `skills/verification-before-completion/SKILL.md` (+87 lines)
- `skills/subagent-driven-development/SKILL.md` (+114 lines)
- `skills/subagent-driven-development/implementer-prompt.md` (+40 lines)

**New (2):**
- `skills/verification-before-completion/SKILL.test.md` (68 lines)
- `skills/subagent-driven-development/SKILL.test.md` (67 lines)

---

## v4.1.0 (2026-01-30) - Beads Fork

### Major Feature: Epic Verifier Agent

New dedicated agent and skill for epic completion verification. Separates verification from implementation to prevent self-certification bias.

**Problem:** Implementer subagents were verifying their own work, leading to rubber-stamp approvals and missed issues. Verification steps were skippable.

**Solution:** Created a dedicated `epic-verifier` agent that runs systematically after all implementation tasks close.

**What it does:**
- Engineering Checklist: YAGNI, plan drift, test coverage, regressions, docs, security
- Rule-of-Five review on files with >50 lines changed
- Produces PASS/FAIL verdict with file:line evidence
- Does NOT fix issues - reports them for implementers

**Files Added (3):**
- agents/epic-verifier.md - Agent definition with full verification process
- skills/epic-verifier/SKILL.md - Skill documentation with dispatch guidance
- skills/epic-verifier/verifier-prompt.md - Prompt template with context slots

---

### Major Feature: Subagent-Driven Development Overhaul

Comprehensive documentation additions to `subagent-driven-development` skill, making orchestration patterns explicit and production-ready.

**Orchestrator State Machine**

Documented 7 explicit states with transitions:
- INIT → LOADING → DISPATCH → MONITOR → REVIEW → CLOSE → COMPLETE

Each state has defined entry conditions, actions, and exit conditions.

**Wave Orchestration with Native Task Tracking**

Shows how to use Claude Code's TaskCreate tool to track orchestrator state:
- Conflict check task
- Wave tasks with blocked dependencies
- Implementation and review sub-tasks
- Wave summary tasks

**Background Execution with Polling**

Documents the `run_in_background: true` pattern for true parallelism:
- Dispatch multiple implementations simultaneously
- Await completion notifications, Read output files for verdicts
- Immediately dispatch reviews as implementations finish
- Better throughput than sequential dispatch

**Budget Tier Selection**

Model selection matrix based on Claude Code subscription tier:

| Role | max-20x | max-5x | pro/api |
|------|---------|--------|---------|
| Orchestrator | opus | opus | sonnet |
| Implementer | opus | sonnet | haiku |
| Reviewer | opus | sonnet | sonnet |
| Verifier | opus | sonnet | sonnet |

**Dispatch Decision Logic**

Verification tasks route to `epic-verifier` agent instead of generic implementers:
- Detects "verification" or "verify" in task title
- Includes decision function example
- Flow diagram showing routing

**Review Pipeline Parallelism**

Documents parallel review dispatch:
- Spec review + code review can run simultaneously
- Both must pass before task closes
- Reduces latency compared to sequential

**Failure Recovery Patterns**

Documents how to handle common failures:
- Subagent timeout → retry with smaller scope
- Subagent FAIL verdict → orchestrator fixes or re-dispatches
- Conflicting file modifications → manual resolution
- Context exceeded → split task

---

### New: Beads Setup Script

Added `scripts/setup-beads-local.sh` for one-command beads setup with worktree support.

**What it does:**
1. Installs beads via brew/npm/go if not present
2. Initializes beads in stealth mode (`.beads/` stays local)
3. Adds worktree auto-exclude to shell config

**Worktree support features:**
- `bdwt` function - manually add `.beads/` to worktree's local exclude
- `bdwtauto` function - automatically runs on directory change
- Works with both bash and zsh
- Caches last repo root to avoid repeated checks

---

### Other Changes

**plan2beads updates:**
- Now routes Epic Verification tasks to `epic-verifier` agent in dispatch guidance

**Prompt template updates:**
- Added model parameters to implementer/reviewer prompt templates
- Minor clarifications to spec-reviewer and code-quality-reviewer prompts

**Skills updates:**
- beads skill: Added cross-reference to setup script
- writing-plans: Minor documentation fixes

**Cleanup:**
- Removed old design documents from docs/plans/ (2025 files)

### Files Changed (12)

**New Files (4):**
- agents/epic-verifier.md
- skills/epic-verifier/SKILL.md
- skills/epic-verifier/verifier-prompt.md
- scripts/setup-beads-local.sh

**Modified (8):**
- commands/plan2beads.md (+155 lines across multiple commits)
- skills/subagent-driven-development/SKILL.md (+359 lines)
- skills/subagent-driven-development/implementer-prompt.md
- skills/subagent-driven-development/spec-reviewer-prompt.md
- skills/subagent-driven-development/code-quality-reviewer-prompt.md
- skills/beads/SKILL.md
- skills/writing-plans/SKILL.md
- README.md (beads setup instructions)

---

## v4.0.11 (2026-01-28) - Beads Fork

### Simplify: Single Epic Verification Task with Explicit Checklist

Replaced the 4-task verification chain with a single "Epic Verification" task containing an explicit step-by-step checklist.

**Problem:** Despite v4.0.9-v4.0.10 adding a 4-task verification chain with "CRITICAL" callouts, agents still skipped creating the verification tasks when the plan already had a "Final Verification" task. More documentation didn't prevent rationalization.

**Solution:** Mirror the planning phase pattern. During planning, the Plan Verification Checklist works because it's explicit—the agent sees checkboxes and fills them in. Apply the same pattern to epic completion.

**Changes:**
- Replaced 4 verification tasks (rule-of-five, code review, spec verification, gate) with ONE task
- New task has explicit step-by-step checklist with checkboxes:
  1. Review cumulative changes (`git diff main...HEAD --stat`)
  2. Automated checks (tests, build, typecheck)
  3. Rule-of-five on files with >50 lines changed
  4. Engineering checklist (Complete, YAGNI, Minimal, No drift, Key Decisions)
  5. Final confirmation
- Updated Step 6 summary to reflect simplified structure

**Why this is better:**
- Same pattern as planning (explicit checklist works there)
- Agent sees exactly what to do, not vague "apply rule-of-five to artifacts"
- Single task is simpler than 4-task chain
- Checklist items are concrete: "Run `git diff main...HEAD --stat`" vs "Execute /rule-of-five"

**Files Changed (1):**
- commands/plan2beads.md (section 4f rewritten, Step 6 updated)

---

## v4.0.10 (2026-01-27) - Beads Fork

### Fix: Verification Chain Always Required

Fixed issue where `plan2beads` would skip creating the verification task chain if the plan already included a verification task (e.g., "Task 10: Verify Build and Tests").

**Root cause:** The verification chain creation logic didn't distinguish between:
- **Engineering verification** (typecheck, tests, build) — what plans often include
- **Process verification** (rule-of-five, code review, spec compliance) — what plan2beads should add

**Changes:**
- Added CRITICAL callout: verification chain must be added REGARDLESS of plan content
- Renamed "Plan Verification Checklist" → "Spec Verification" for clarity
- Added engineering verification checklist with 7 checks:
  - Complete — all requirements addressed
  - Accurate — file paths/commands match plan
  - YAGNI — no extra features added
  - Minimal — simplest solution
  - Not over-engineered — no unnecessary abstractions
  - Key Decisions followed — matches plan's decisions
  - No drift — didn't stray without documenting why
- Updated summary to clarify chain is "ALWAYS added, not from plan"

**Files Changed (1):**
- commands/plan2beads.md (+22 lines)

## v4.0.9 (2026-01-27) - Beads Fork

### Feature: Epic Verification Enforcement

Ensures epic completion verification steps (rule-of-five, code-review, plan verification checklist) are structurally enforced via beads dependencies, not just documented as text.

**Key Decisions:**
- **Separate verification issues over text criteria:** Beads dependencies provide structural sequencing; text criteria are easily skipped
- **Verifiable acceptance criteria over procedural instructions:** "Invoke /rule-of-five" is unverifiable; "Show TaskList with 5 completed passes" is verifiable
- **Two-layer enforcement:** Beads dependencies for sequencing + spec reviewer for verification within each issue
- **Defensive check in finishing-a-development-branch:** Catches legacy epics that predate this change

**plan2beads: 4 Verification Tasks**

Instead of a single "Verification Gate" task with text acceptance criteria, `plan2beads` now creates 4 verification tasks with explicit dependencies:

1. **Rule-of-Five (N+1)** — blocked by all implementation tasks
2. **Code Review (N+2)** — blocked by rule-of-five
3. **Plan Verification (N+3)** — blocked by code review
4. **Verification Gate (N+4)** — blocked by plan verification

Each task has:
- `## Required evidence for spec reviewer` section with specific verification criteria
- Explicit acceptance criteria the spec reviewer can objectively check
- Dependencies that enforce correct execution order

**finishing-a-development-branch: Legacy Epic Check**

Added Step 0 that checks for verification tasks before proceeding:
- **Verification tasks not closed** → STOP, list open tasks
- **No verification tasks (legacy epic)** → WARNING, proceed with caution
- **All verification tasks closed** → Proceed to Step 1

**subagent-driven-development: Updated Flow**

- Removed redundant "Final code review" node from flow diagram (now handled as verification task)
- Added `## Verification Tasks` section documenting that verification tasks flow through the same dispatch loop
- Includes example showing rule-of-five task dispatch/review cycle

### Files Changed (3)

**Commands (1):**
- commands/plan2beads.md (+98 lines across 3 commits)

**Skills (2):**
- skills/finishing-a-development-branch/SKILL.md (+44 lines)
- skills/subagent-driven-development/SKILL.md (+57 lines across 4 commits)

## v4.0.8 (2026-01-26) - Beads Fork

### Feature: Enhanced Context Preservation

Three improvements to preserve architectural context across the planning-to-execution workflow.

**Key Decisions in Plan Headers**

Plans now require a `## Key Decisions` section in the header template, documenting 3-5 architectural decisions with rationale. This ensures implementers understand WHY choices were made, not just WHAT to build.

- `writing-plans`: Added Key Decisions section to header template with guidance
- `plan2beads`: Copies Key Decisions to TOP of epic description for visibility via `bd show`
- Backward compatible: older plans without Key Decisions still convert with a warning

**Task-Level Context Sections**

Task templates now support optional but recommended context sections:
- `Purpose:` — Why this task exists (1 sentence)
- `Not In Scope:` — What this task should NOT do (prevents overbuilding)
- `Gotchas:` — Known issues or quirks discovered during planning

These are RECOMMENDED, not required, to avoid boilerplate when context is obvious.

**Cross-Wave Summary Comments**

`subagent-driven-development` now includes guidance to post wave summary comments after each wave completes:

```bash
bd comments add <epic-id> "Wave N complete:
- Closed: hub-abc.1, hub-abc.2
- Conventions established: [patterns, naming, style choices]
- Notes for future waves: [anything Wave N+1 should know]"
```

This propagates implementation conventions from earlier waves to later waves, preventing inconsistency across parallel subagents.

**Verification Checklist Updates**

Plan Verification Checklist now includes:
- `Key Decisions documented` — Are 3-5 key decisions captured with rationale?
- `Context sections present` — Do non-obvious tasks have Purpose? Scope-boundary tasks have Not In Scope?

### Files Changed (3)

**Skills (2):**
- skills/writing-plans/SKILL.md (+35 lines across 3 commits)
- skills/subagent-driven-development/SKILL.md (+34 lines)

**Commands (1):**
- commands/plan2beads.md (+11 lines)

## v4.0.7 (2026-01-23) - Beads Fork

### Major Feature: Native Task Tool Integration

Integrated Claude Code's native task tools (TaskCreate, TaskGet, TaskUpdate, TaskList) as a complementary layer to beads for fine-grained quality gate enforcement.

**Key insight:** Beads tracks WHAT work to do (features/tasks, 1-4 hours). Native tasks track HOW progress is made within those items (quality gates, 5-30 min).

**12 skills + 1 command now enforce quality gates with task dependencies:**

| Skill/Command | Tasks | Purpose |
|-------|-------|---------|
| systematic-debugging | 4 phase tasks | Enforce "NO FIXES BEFORE PHASE 1" iron law |
| writing-skills | 3 RED/GREEN/REFACTOR tasks | Enforce "NO SKILL WITHOUT FAILING TEST" |
| rule-of-five | 5 sequential pass tasks | Enforce all 5 passes with dependencies |
| receiving-code-review | 5 response tasks | VERIFY step blocks IMPLEMENT |
| verification-before-completion | 1 evidence task | Cannot claim done without verification |
| writing-plans | 7 tasks | Plan checklist + rule-of-five enforcement |
| finishing-a-development-branch | 4 tasks | Test verification gate before merge |
| plan2beads | 5 conversion tasks | Track multi-step conversion process |
| executing-plans | 3 batch tasks | Checkpoint + feedback between batches |
| subagent-driven-development | 3 wave tasks | File conflict verification |
| test-driven-development | 3 per-feature tasks | RED/GREEN/REFACTOR enforcement |
| using-git-worktrees | 6 setup tasks | Verification steps tracked |

**Pattern:** Each skill creates tasks with `addBlockedBy` dependencies. Skipping phases becomes visible in TaskList, and blocked tasks cannot be marked in_progress.

**Documentation:**
- Added "Native Task Integration" section to using-superpowers skill
- Documented task ID capture pattern for dependencies
- Listed all skills using this pattern with task counts

**Platform support:**
- OpenCode: TaskCreate/TaskUpdate/TaskList/TaskGet → `update_plan`
- Codex: TaskCreate/TaskUpdate/TaskList/TaskGet → `update_plan`

**Test updates:**
- Tests now accept both TaskCreate and legacy TodoWrite patterns
- Explicit skill request tests filter task tool calls

### Files Changed (23 total)

**Skills (12):**
- skills/systematic-debugging/SKILL.md
- skills/writing-skills/SKILL.md
- skills/rule-of-five/SKILL.md
- skills/receiving-code-review/SKILL.md
- skills/verification-before-completion/SKILL.md
- skills/writing-plans/SKILL.md
- skills/finishing-a-development-branch/SKILL.md
- skills/executing-plans/SKILL.md
- skills/subagent-driven-development/SKILL.md
- skills/test-driven-development/SKILL.md
- skills/using-git-worktrees/SKILL.md
- skills/using-superpowers/SKILL.md

**Commands (1):**
- commands/plan2beads.md

**Supporting files (10):**
- skills/writing-skills/persuasion-principles.md
- tests/claude-code/test-subagent-driven-development-integration.sh
- tests/explicit-skill-requests/run-test.sh
- tests/explicit-skill-requests/run-multiturn-test.sh
- docs/testing.md
- .opencode/plugin/superpowers.js
- .opencode/INSTALL.md
- .codex/superpowers-bootstrap.md
- docs/README.opencode.md
- docs/README.codex.md

## v4.0.6 (2026-01-19) - Beads Fork

### Improvements

**Enhanced plan verification enforcement**

Added enforcement mechanisms to ensure Plan Verification Checklist and rule-of-five are ALWAYS applied during plan writing and at epic completion.

**writing-plans skill:**
- Added "Mandatory Todos (Enforcement)" section - 7 todos created at plan start that must be completed before ExitPlanMode
- Added "Required Announcements" section - structured format for announcing verification phases with audit trail
- Added "Plan Document Footer (Required)" section - every plan must end with a Verification Record documenting checklist results and rule-of-five changes
- Fixed skill reference syntax (changed @ syntax to backtick format per writing-skills guidelines)

**plan2beads command:**
- Added "4f. Verification Gate Task (Required)" - every epic now gets a final gate task that depends on ALL other tasks
- Gate acceptance criteria enforces: tests pass, build succeeds, no TypeScript errors, invoke /rule-of-five, invoke /requesting-code-review, re-run Plan Verification Checklist, update docs
- Updated Step 6 results display to include gate task and completion workflow

**Why this matters:** Previously, verification was marked "REQUIRED" but nothing enforced it. Now:
1. TodoWrite tracks verification during planning (visible, can't skip)
2. Plan document embeds verification record (audit trail)
3. Gate task blocks epic completion until verification done

**New: beads skill**

Comprehensive reference for AI agents using the beads (bd) CLI:
- Permission avoidance rules (semicolons, multi-line content, temp files)
- Command quick reference (issue operations, queries, maintenance)
- Dependency management (types, validation, deadlock detection)
- Workflow patterns (autonomous work loop, session end protocol)
- Troubleshooting (sync, worktrees, daemon issues)

Cross-references added to:
- `plan2beads` - REQUIRED BACKGROUND
- `executing-plans` - REQUIRED BACKGROUND
- `subagent-driven-development` - REQUIRED BACKGROUND

## v4.0.5 (2026-01-19) - Beads Fork

### Fixes

**Fixed plan2beads acceptance criteria guidance**

The `--acceptance` flag documentation incorrectly recommended using semicolons as delimiters. Semicolons with surrounding spaces (` ; `) trigger Claude Code's permission system deny rules, causing approval prompts even when the semicolon is inside a quoted string argument.

**Corrected guidance:**
- Never use semicolons in `--acceptance`
- Use commas: `--acceptance "Criterion 1, Criterion 2, Criterion 3"`
- Or use ANSI-C quoting with newlines: `--acceptance $'Criterion 1\nCriterion 2\nCriterion 3'`

The newline syntax displays better in `bd show` output, with each criterion on its own line.

**Root cause:** Claude Code's permission pattern matching operates on the raw command string before shell parsing, so quoted semicolons still match the ` ; ` deny pattern.

## v4.0.4 (2026-01-18) - Beads Fork

### Fork Changes

This version represents the initial beads-integrated fork with customizations for persistent issue tracking and dependency-aware execution.

**New: rule-of-five skill**

5-pass quality review for significant artifacts (>50 lines):
1. Draft - Get it working
2. Correctness - Verify logic and edge cases
3. Clarity - Improve readability
4. Edge Cases - Handle failures gracefully
5. Excellence - Polish for production

**New: plan2beads command**

Converts markdown implementation plans to beads epics with proper dependencies. Parses `Depends on:` and `Files:` sections from plan tasks.

**Beads integration across skills**

- `writing-plans` - Tasks include `Depends on:` and `Files:` sections for dependency tracking
- `executing-plans` - Uses `bd ready`, `bd blocked`, `bd close` for dependency-aware batch execution
- `subagent-driven-development` - Wave-based parallel dispatch with file conflict detection

**Rule-of-five as required gate**

`executing-plans` now requires rule-of-five review before any commit with >50 lines changed. Not optional.

**Metadata updates**

- Repository references updated to `schlenks/superpowers-bd` fork
- README updated with Beads Customizations section

## v4.0.3 (2025-12-26)

### Improvements

**Strengthened using-superpowers skill for explicit skill requests**

Addressed a failure mode where Claude would skip invoking a skill even when the user explicitly requested it by name (e.g., "subagent-driven-development, please"). Claude would think "I know what that means" and start working directly instead of loading the skill.

Changes:
- Updated "The Rule" to say "Invoke relevant or requested skills" instead of "Check for skills" - emphasizing active invocation over passive checking
- Added "BEFORE any response or action" - the original wording only mentioned "response" but Claude would sometimes take action without responding first
- Added reassurance that invoking a wrong skill is okay - reduces hesitation
- Added new red flag: "I know what that means" → Knowing the concept ≠ using the skill

**Added explicit skill request tests**

New test suite in `tests/explicit-skill-requests/` that verifies Claude correctly invokes skills when users request them by name. Includes single-turn and multi-turn test scenarios.

## v4.0.2 (2025-12-23)

### Fixes

**Slash commands now user-only**

Added `disable-model-invocation: true` to all three slash commands (`/brainstorm`, `/execute-plan`, `/write-plan`). Claude can no longer invoke these commands via the Skill tool—they're restricted to manual user invocation only.

The underlying skills (`superpowers:brainstorming`, `superpowers:executing-plans`, `superpowers:writing-plans`) remain available for Claude to invoke autonomously. This change prevents confusion when Claude would invoke a command that just redirects to a skill anyway.

## v4.0.1 (2025-12-23)

### Fixes

**Clarified how to access skills in Claude Code**

Fixed a confusing pattern where Claude would invoke a skill via the Skill tool, then try to Read the skill file separately. The `using-superpowers` skill now explicitly states that the Skill tool loads skill content directly—no need to read files.

- Added "How to Access Skills" section to `using-superpowers`
- Changed "read the skill" → "invoke the skill" in instructions
- Updated slash commands to use fully qualified skill names (e.g., `superpowers:brainstorming`)

**Added GitHub thread reply guidance to receiving-code-review** (h/t @ralphbean)

Added a note about replying to inline review comments in the original thread rather than as top-level PR comments.

**Added automation-over-documentation guidance to writing-skills** (h/t @EthanJStark)

Added guidance that mechanical constraints should be automated, not documented—save skills for judgment calls.

## v4.0.0 (2025-12-17)

### New Features

**Two-stage code review in subagent-driven-development**

Subagent workflows now use two separate review stages after each task:

1. **Spec compliance review** - Skeptical reviewer verifies implementation matches spec exactly. Catches missing requirements AND over-building. Won't trust implementer's report—reads actual code.

2. **Code quality review** - Only runs after spec compliance passes. Reviews for clean code, test coverage, maintainability.

This catches the common failure mode where code is well-written but doesn't match what was requested. Reviews are loops, not one-shot: if reviewer finds issues, implementer fixes them, then reviewer checks again.

Other subagent workflow improvements:
- Controller provides full task text to workers (not file references)
- Workers can ask clarifying questions before AND during work
- Self-review checklist before reporting completion
- Plan read once at start, extracted to TodoWrite

New prompt templates in `skills/subagent-driven-development/`:
- `implementer-prompt.md` - Includes self-review checklist, encourages questions
- `spec-reviewer-prompt.md` - Skeptical verification against requirements
- `code-quality-reviewer-prompt.md` - Standard code review

**Debugging techniques consolidated with tools**

`systematic-debugging` now bundles supporting techniques and tools:
- `root-cause-tracing.md` - Trace bugs backward through call stack
- `defense-in-depth.md` - Add validation at multiple layers
- `condition-based-waiting.md` - Replace arbitrary timeouts with condition polling
- `find-polluter.sh` - Bisection script to find which test creates pollution
- `condition-based-waiting-example.ts` - Complete implementation from real debugging session

**Testing anti-patterns reference**

`test-driven-development` now includes `testing-anti-patterns.md` covering:
- Testing mock behavior instead of real behavior
- Adding test-only methods to production classes
- Mocking without understanding dependencies
- Incomplete mocks that hide structural assumptions

**Skill test infrastructure**

Three new test frameworks for validating skill behavior:

`tests/skill-triggering/` - Validates skills trigger from naive prompts without explicit naming. Tests 6 skills to ensure descriptions alone are sufficient.

`tests/claude-code/` - Integration tests using `claude -p` for headless testing. Verifies skill usage via session transcript (JSONL) analysis. Includes `analyze-token-usage.py` for cost tracking.

`tests/subagent-driven-dev/` - End-to-end workflow validation with two complete test projects:
- `go-fractals/` - CLI tool with Sierpinski/Mandelbrot (10 tasks)
- `svelte-todo/` - CRUD app with localStorage and Playwright (12 tasks)

### Major Changes

**DOT flowcharts as executable specifications**

Rewrote key skills using DOT/GraphViz flowcharts as the authoritative process definition. Prose becomes supporting content.

**The Description Trap** (documented in `writing-skills`): Discovered that skill descriptions override flowchart content when descriptions contain workflow summaries. Claude follows the short description instead of reading the detailed flowchart. Fix: descriptions must be trigger-only ("Use when X") with no process details.

**Skill priority in using-superpowers**

When multiple skills apply, process skills (brainstorming, debugging) now explicitly come before implementation skills. "Build X" triggers brainstorming first, then domain skills.

**brainstorming trigger strengthened**

Description changed to imperative: "You MUST use this before any creative work—creating features, building components, adding functionality, or modifying behavior."

### Breaking Changes

**Skill consolidation** - Six standalone skills merged:
- `root-cause-tracing`, `defense-in-depth`, `condition-based-waiting` → bundled in `systematic-debugging/`
- `testing-skills-with-subagents` → bundled in `writing-skills/`
- `testing-anti-patterns` → bundled in `test-driven-development/`
- `sharing-skills` removed (obsolete)

### Other Improvements

- **render-graphs.js** - Tool to extract DOT diagrams from skills and render to SVG
- **Rationalizations table** in using-superpowers - Scannable format including new entries: "I need more context first", "Let me explore first", "This feels productive"
- **docs/testing.md** - Guide to testing skills with Claude Code integration tests

---

## v3.6.2 (2025-12-03)

### Fixed

- **Linux Compatibility**: Fixed polyglot hook wrapper (`run-hook.cmd`) to use POSIX-compliant syntax
  - Replaced bash-specific `${BASH_SOURCE[0]:-$0}` with standard `$0` on line 16
  - Resolves "Bad substitution" error on Ubuntu/Debian systems where `/bin/sh` is dash
  - Fixes #141

---

## v3.5.1 (2025-11-24)

### Changed

- **OpenCode Bootstrap Refactor**: Switched from `chat.message` hook to `session.created` event for bootstrap injection
  - Bootstrap now injects at session creation via `session.prompt()` with `noReply: true`
  - Explicitly tells the model that using-superpowers is already loaded to prevent redundant skill loading
  - Consolidated bootstrap content generation into shared `getBootstrapContent()` helper
  - Cleaner single-implementation approach (removed fallback pattern)

---

## v3.5.0 (2025-11-23)

### Added

- **OpenCode Support**: Native JavaScript plugin for OpenCode.ai
  - Custom tools: `use_skill` and `find_skills`
  - Message insertion pattern for skill persistence across context compaction
  - Automatic context injection via chat.message hook
  - Auto re-injection on session.compacted events
  - Three-tier skill priority: project > personal > superpowers
  - Project-local skills support (`.opencode/skills/`)
  - Shared core module (`lib/skills-core.js`) for code reuse with Codex
  - Automated test suite with proper isolation (`tests/opencode/`)
  - Platform-specific documentation (`docs/README.opencode.md`, `docs/README.codex.md`)

### Changed

- **Refactored Codex Implementation**: Now uses shared `lib/skills-core.js` ES module
  - Eliminates code duplication between Codex and OpenCode
  - Single source of truth for skill discovery and parsing
  - Codex successfully loads ES modules via Node.js interop

- **Improved Documentation**: Rewrote README to explain problem/solution clearly
  - Removed duplicate sections and conflicting information
  - Added complete workflow description (brainstorm → plan → execute → finish)
  - Simplified platform installation instructions
  - Emphasized skill-checking protocol over automatic activation claims

---

## v3.4.1 (2025-10-31)

### Improvements

- Optimized superpowers bootstrap to eliminate redundant skill execution. The `using-superpowers` skill content is now provided directly in session context, with clear guidance to use the Skill tool only for other skills. This reduces overhead and prevents the confusing loop where agents would execute `using-superpowers` manually despite already having the content from session start.

## v3.4.0 (2025-10-30)

### Improvements

- Simplified `brainstorming` skill to return to original conversational vision. Removed heavyweight 6-phase process with formal checklists in favor of natural dialogue: ask questions one at a time, then present design in 200-300 word sections with validation. Keeps documentation and implementation handoff features.

## v3.3.1 (2025-10-28)

### Improvements

- Updated `brainstorming` skill to require autonomous recon before questioning, encourage recommendation-driven decisions, and prevent agents from delegating prioritization back to humans.
- Applied writing clarity improvements to `brainstorming` skill following Strunk's "Elements of Style" principles (omitted needless words, converted negative to positive form, improved parallel construction).

### Bug Fixes

- Clarified `writing-skills` guidance so it points to the correct agent-specific personal skill directories (`~/.claude/skills` for Claude Code, `~/.codex/skills` for Codex).

## v3.3.0 (2025-10-28)

### New Features

**Experimental Codex Support**
- Added unified `superpowers-codex` script with bootstrap/use-skill/find-skills commands
- Cross-platform Node.js implementation (works on Windows, macOS, Linux)
- Namespaced skills: `superpowers:skill-name` for superpowers skills, `skill-name` for personal
- Personal skills override superpowers skills when names match
- Clean skill display: shows name/description without raw frontmatter
- Helpful context: shows supporting files directory for each skill
- Tool mapping for Codex: TodoWrite→update_plan, subagents→manual fallback, etc.
- Bootstrap integration with minimal AGENTS.md for automatic startup
- Complete installation guide and bootstrap instructions specific to Codex

**Key differences from Claude Code integration:**
- Single unified script instead of separate tools
- Tool substitution system for Codex-specific equivalents
- Simplified subagent handling (manual work instead of delegation)
- Updated terminology: "Superpowers skills" instead of "Core skills"

### Files Added
- `.codex/INSTALL.md` - Installation guide for Codex users
- `.codex/superpowers-bootstrap.md` - Bootstrap instructions with Codex adaptations
- `.codex/superpowers-codex` - Unified Node.js executable with all functionality

**Note:** Codex support is experimental. The integration provides core superpowers functionality but may require refinement based on user feedback.

## v3.2.3 (2025-10-23)

### Improvements

**Updated using-superpowers skill to use Skill tool instead of Read tool**
- Changed skill invocation instructions from Read tool to Skill tool
- Updated description: "using Read tool" → "using Skill tool"
- Updated step 3: "Use the Read tool" → "Use the Skill tool to read and run"
- Updated rationalization list: "Read the current version" → "Run the current version"

The Skill tool is the proper mechanism for invoking skills in Claude Code. This update corrects the bootstrap instructions to guide agents toward the correct tool.

### Files Changed
- Updated: `skills/using-superpowers/SKILL.md` - Changed tool references from Read to Skill

## v3.2.2 (2025-10-21)

### Improvements

**Strengthened using-superpowers skill against agent rationalization**
- Added EXTREMELY-IMPORTANT block with absolute language about mandatory skill checking
  - "If even 1% chance a skill applies, you MUST read it"
  - "You do not have a choice. You cannot rationalize your way out."
- Added MANDATORY FIRST RESPONSE PROTOCOL checklist
  - 5-step process agents must complete before any response
  - Explicit "responding without this = failure" consequence
- Added Common Rationalizations section with 8 specific evasion patterns
  - "This is just a simple question" → WRONG
  - "I can check files quickly" → WRONG
  - "Let me gather information first" → WRONG
  - Plus 5 more common patterns observed in agent behavior

These changes address observed agent behavior where they rationalize around skill usage despite clear instructions. The forceful language and pre-emptive counter-arguments aim to make non-compliance harder.

### Files Changed
- Updated: `skills/using-superpowers/SKILL.md` - Added three layers of enforcement to prevent skill-skipping rationalization

## v3.2.1 (2025-10-20)

### New Features

**Code reviewer agent now included in plugin**
- Added `superpowers:code-reviewer` agent to plugin's `agents/` directory
- Agent provides systematic code review against plans and coding standards
- Previously required users to have personal agent configuration
- All skill references updated to use namespaced `superpowers:code-reviewer`
- Fixes #55

### Files Changed
- New: `agents/code-reviewer.md` - Agent definition with review checklist and output format
- Updated: `skills/requesting-code-review/SKILL.md` - References to `superpowers:code-reviewer`
- Updated: `skills/subagent-driven-development/SKILL.md` - References to `superpowers:code-reviewer`

## v3.2.0 (2025-10-18)

### New Features

**Design documentation in brainstorming workflow**
- Added Phase 4: Design Documentation to brainstorming skill
- Design documents now written to `docs/plans/YYYY-MM-DD-<topic>-design.md` before implementation
- Restores functionality from original brainstorming command that was lost during skill conversion
- Documents written before worktree setup and implementation planning
- Tested with subagent to verify compliance under time pressure

### Breaking Changes

**Skill reference namespace standardization**
- All internal skill references now use `superpowers:` namespace prefix
- Updated format: `superpowers:test-driven-development` (previously just `test-driven-development`)
- Affects all REQUIRED SUB-SKILL, RECOMMENDED SUB-SKILL, and REQUIRED BACKGROUND references
- Aligns with how skills are invoked using the Skill tool
- Files updated: brainstorming, executing-plans, subagent-driven-development, systematic-debugging, testing-skills-with-subagents, writing-plans, writing-skills

### Improvements

**Design vs implementation plan naming**
- Design documents use `-design.md` suffix to prevent filename collisions
- Implementation plans continue using existing `YYYY-MM-DD-<feature-name>.md` format
- Both stored in `docs/plans/` directory with clear naming distinction

## v3.1.1 (2025-10-17)

### Bug Fixes

- **Fixed command syntax in README** (#44) - Updated all command references to use correct namespaced syntax (`/superpowers:brainstorm` instead of `/brainstorm`). Plugin-provided commands are automatically namespaced by Claude Code to avoid conflicts between plugins.

## v3.1.0 (2025-10-17)

### Breaking Changes

**Skill names standardized to lowercase**
- All skill frontmatter `name:` fields now use lowercase kebab-case matching directory names
- Examples: `brainstorming`, `test-driven-development`, `using-git-worktrees`
- All skill announcements and cross-references updated to lowercase format
- This ensures consistent naming across directory names, frontmatter, and documentation

### New Features

**Enhanced brainstorming skill**
- Added Quick Reference table showing phases, activities, and tool usage
- Added copyable workflow checklist for tracking progress
- Added decision flowchart for when to revisit earlier phases
- Added comprehensive AskUserQuestion tool guidance with concrete examples
- Added "Question Patterns" section explaining when to use structured vs open-ended questions
- Restructured Key Principles as scannable table

**Anthropic best practices integration**
- Added `skills/writing-skills/anthropic-best-practices.md` - Official Anthropic skill authoring guide
- Referenced in writing-skills SKILL.md for comprehensive guidance
- Provides patterns for progressive disclosure, workflows, and evaluation

### Improvements

**Skill cross-reference clarity**
- All skill references now use explicit requirement markers:
  - `**REQUIRED BACKGROUND:**` - Prerequisites you must understand
  - `**REQUIRED SUB-SKILL:**` - Skills that must be used in workflow
  - `**Complementary skills:**` - Optional but helpful related skills
- Removed old path format (`skills/collaboration/X` → just `X`)
- Updated Integration sections with categorized relationships (Required vs Complementary)
- Updated cross-reference documentation with best practices

**Alignment with Anthropic best practices**
- Fixed description grammar and voice (fully third-person)
- Added Quick Reference tables for scanning
- Added workflow checklists Claude can copy and track
- Appropriate use of flowcharts for non-obvious decision points
- Improved scannable table formats
- All skills well under 500-line recommendation

### Bug Fixes

- **Re-added missing command redirects** - Restored `commands/brainstorm.md` and `commands/write-plan.md` that were accidentally removed in v3.0 migration
- Fixed `defense-in-depth` name mismatch (was `Defense-in-Depth-Validation`)
- Fixed `receiving-code-review` name mismatch (was `Code-Review-Reception`)
- Fixed `commands/brainstorm.md` reference to correct skill name
- Removed references to non-existent related skills

### Documentation

**writing-skills improvements**
- Updated cross-referencing guidance with explicit requirement markers
- Added reference to Anthropic's official best practices
- Improved examples showing proper skill reference format

## v3.0.1 (2025-10-16)

### Changes

We now use Anthropic's first-party skills system!

## v2.0.2 (2025-10-12)

### Bug Fixes

- **Fixed false warning when local skills repo is ahead of upstream** - The initialization script was incorrectly warning "New skills available from upstream" when the local repository had commits ahead of upstream. The logic now correctly distinguishes between three git states: local behind (should update), local ahead (no warning), and diverged (should warn).

## v2.0.1 (2025-10-12)

### Bug Fixes

- **Fixed session-start hook execution in plugin context** (#8, PR #9) - The hook was failing silently with "Plugin hook error" preventing skills context from loading. Fixed by:
  - Using `${BASH_SOURCE[0]:-$0}` fallback when BASH_SOURCE is unbound in Claude Code's execution context
  - Adding `|| true` to handle empty grep results gracefully when filtering status flags

---

# Superpowers v2.0.0 Release Notes

## Overview

Superpowers v2.0 makes skills more accessible, maintainable, and community-driven through a major architectural shift.

The headline change is **skills repository separation**: all skills, scripts, and documentation have moved from the plugin into a dedicated repository ([obra/superpowers-skills](https://github.com/obra/superpowers-skills)). This transforms superpowers from a monolithic plugin into a lightweight shim that manages a local clone of the skills repository. Skills auto-update on session start. Users fork and contribute improvements via standard git workflows. The skills library versions independently from the plugin.

Beyond infrastructure, this release adds nine new skills focused on problem-solving, research, and architecture. We rewrote the core **using-skills** documentation with imperative tone and clearer structure, making it easier for Claude to understand when and how to use skills. **find-skills** now outputs paths you can paste directly into the Read tool, eliminating friction in the skills discovery workflow.

Users experience seamless operation: the plugin handles cloning, forking, and updating automatically. Contributors find the new architecture makes improving and sharing skills trivial. This release lays the foundation for skills to evolve rapidly as a community resource.

## Breaking Changes

### Skills Repository Separation

**The biggest change:** Skills no longer live in the plugin. They've been moved to a separate repository at [obra/superpowers-skills](https://github.com/obra/superpowers-skills).

**What this means for you:**

- **First install:** Plugin automatically clones skills to `~/.config/superpowers/skills/`
- **Forking:** During setup, you'll be offered the option to fork the skills repo (if `gh` is installed)
- **Updates:** Skills auto-update on session start (fast-forward when possible)
- **Contributing:** Work on branches, commit locally, submit PRs to upstream
- **No more shadowing:** Old two-tier system (personal/core) replaced with single-repo branch workflow

**Migration:**

If you have an existing installation:
1. Your old `~/.config/superpowers/.git` will be backed up to `~/.config/superpowers/.git.bak`
2. Old skills will be backed up to `~/.config/superpowers/skills.bak`
3. Fresh clone of obra/superpowers-skills will be created at `~/.config/superpowers/skills/`

### Removed Features

- **Personal superpowers overlay system** - Replaced with git branch workflow
- **setup-personal-superpowers hook** - Replaced by initialize-skills.sh

## New Features

### Skills Repository Infrastructure

**Automatic Clone & Setup** (`lib/initialize-skills.sh`)
- Clones obra/superpowers-skills on first run
- Offers fork creation if GitHub CLI is installed
- Sets up upstream/origin remotes correctly
- Handles migration from old installation

**Auto-Update**
- Fetches from tracking remote on every session start
- Auto-merges with fast-forward when possible
- Notifies when manual sync needed (branch diverged)
- Uses pulling-updates-from-skills-repository skill for manual sync

### New Skills

**Problem-Solving Skills** (`skills/problem-solving/`)
- **collision-zone-thinking** - Force unrelated concepts together for emergent insights
- **inversion-exercise** - Flip assumptions to reveal hidden constraints
- **meta-pattern-recognition** - Spot universal principles across domains
- **scale-game** - Test at extremes to expose fundamental truths
- **simplification-cascades** - Find insights that eliminate multiple components
- **when-stuck** - Dispatch to right problem-solving technique

**Research Skills** (`skills/research/`)
- **tracing-knowledge-lineages** - Understand how ideas evolved over time

**Architecture Skills** (`skills/architecture/`)
- **preserving-productive-tensions** - Keep multiple valid approaches instead of forcing premature resolution

### Skills Improvements

**using-skills (formerly getting-started)**
- Renamed from getting-started to using-skills
- Complete rewrite with imperative tone (v4.0.0)
- Front-loaded critical rules
- Added "Why" explanations for all workflows
- Always includes /SKILL.md suffix in references
- Clearer distinction between rigid rules and flexible patterns

**writing-skills**
- Cross-referencing guidance moved from using-skills
- Added token efficiency section (word count targets)
- Improved CSO (Claude Search Optimization) guidance

**sharing-skills**
- Updated for new branch-and-PR workflow (v2.0.0)
- Removed personal/core split references

**pulling-updates-from-skills-repository** (new)
- Complete workflow for syncing with upstream
- Replaces old "updating-skills" skill

### Tools Improvements

**find-skills**
- Now outputs full paths with /SKILL.md suffix
- Makes paths directly usable with Read tool
- Updated help text

**skill-run**
- Moved from scripts/ to skills/using-skills/
- Improved documentation

### Plugin Infrastructure

**Session Start Hook**
- Now loads from skills repository location
- Shows full skills list at session start
- Prints skills location info
- Shows update status (updated successfully / behind upstream)
- Moved "skills behind" warning to end of output

**Environment Variables**
- `SUPERPOWERS_SKILLS_ROOT` set to `~/.config/superpowers/skills`
- Used consistently throughout all paths

## Bug Fixes

- Fixed duplicate upstream remote addition when forking
- Fixed find-skills double "skills/" prefix in output
- Removed obsolete setup-personal-superpowers call from session-start
- Fixed path references throughout hooks and commands

## Documentation

### README
- Updated for new skills repository architecture
- Prominent link to superpowers-skills repo
- Updated auto-update description
- Fixed skill names and references
- Updated Meta skills list

### Testing Documentation
- Added comprehensive testing checklist (`docs/TESTING-CHECKLIST.md`)
- Created local marketplace config for testing
- Documented manual testing scenarios

## Technical Details

### File Changes

**Added:**
- `lib/initialize-skills.sh` - Skills repo initialization and auto-update
- `docs/TESTING-CHECKLIST.md` - Manual testing scenarios
- `.claude-plugin/marketplace.json` - Local testing config

**Removed:**
- `skills/` directory (82 files) - Now in obra/superpowers-skills
- `scripts/` directory - Now in obra/superpowers-skills/skills/using-skills/
- `hooks/setup-personal-superpowers.sh` - Obsolete

**Modified:**
- `hooks/session-start.sh` - Use skills from ~/.config/superpowers/skills
- `commands/brainstorm.md` - Updated paths to SUPERPOWERS_SKILLS_ROOT
- `commands/write-plan.md` - Updated paths to SUPERPOWERS_SKILLS_ROOT
- `commands/execute-plan.md` - Updated paths to SUPERPOWERS_SKILLS_ROOT
- `README.md` - Complete rewrite for new architecture

### Commit History

This release includes:
- 20+ commits for skills repository separation
- PR #1: Amplifier-inspired problem-solving and research skills
- PR #2: Personal superpowers overlay system (later replaced)
- Multiple skill refinements and documentation improvements

## Upgrade Instructions

### Fresh Install

```bash
# In Claude Code
/plugin marketplace add obra/superpowers-marketplace
/plugin install superpowers@superpowers-marketplace
```

The plugin handles everything automatically.

### Upgrading from v1.x

1. **Backup your personal skills** (if you have any):
   ```bash
   cp -r ~/.config/superpowers/skills ~/superpowers-skills-backup
   ```

2. **Update the plugin:**
   ```bash
   /plugin update superpowers
   ```

3. **On next session start:**
   - Old installation will be backed up automatically
   - Fresh skills repo will be cloned
   - If you have GitHub CLI, you'll be offered the option to fork

4. **Migrate personal skills** (if you had any):
   - Create a branch in your local skills repo
   - Copy your personal skills from backup
   - Commit and push to your fork
   - Consider contributing back via PR

## What's Next

### For Users

- Explore the new problem-solving skills
- Try the branch-based workflow for skill improvements
- Contribute skills back to the community

### For Contributors

- Skills repository is now at https://github.com/obra/superpowers-skills
- Fork → Branch → PR workflow
- See skills/meta/writing-skills/SKILL.md for TDD approach to documentation

## Known Issues

None at this time.

## Credits

- Problem-solving skills inspired by Amplifier patterns
- Community contributions and feedback
- Extensive testing and iteration on skill effectiveness

---

**Full Changelog:** https://github.com/obra/superpowers/compare/dd013f6...main
**Skills Repository:** https://github.com/obra/superpowers-skills
**Issues:** https://github.com/obra/superpowers/issues
