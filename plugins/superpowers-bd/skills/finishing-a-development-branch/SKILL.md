---
name: finishing-a-development-branch
description: Use when ALL tasks in an epic or branch are closed and you are ready to integrate the entire body of work - never after individual task completions, never mid-epic
effort: medium
---

# Finishing a Development Branch

## Guard: Do NOT Use Mid-Epic

**STOP.** Before proceeding, check:

1. **Are you a subagent implementing a single task?** -> This skill does NOT apply. Report your evidence and stop.
2. **Are there still open tasks in the epic?** -> This skill does NOT apply. Only the orchestrator at COMPLETE state should invoke this.
3. **Is there an epic with a `completion:*` label?** -> Read it and execute automatically (see Step 3 Auto below). No prompting needed.

**This skill is ONLY for:** The final integration step after ALL work is done. If even one task remains open, do not invoke this skill.

## The Process

### Step 0: Check Epic Verification Tasks (If Applicable)

**Skip if** not working on a beads epic. Otherwise, run `bd list --parent <epic-id>` and check for verification tasks. Three outcomes: open verification tasks (STOP), no verification tasks/legacy (WARNING, proceed), all closed (proceed). See `references/epic-verification.md`.

### Step 1: Verify Tests (Task-Tracked)

Create a "Verify all tests pass" task. Run the project's full test suite.

**Evidence gate:** Mark the task completed only after a fresh test command shows
0 failures and exits 0. If tests fail, stop. See
`references/test-verification.md`.

### Step 1.5: Pre-Merge Simplification (Task-Tracked, Mandatory)

Create a "Pre-merge simplification" task blocked by test verification. Get changed files: first run `git merge-base HEAD main` to get the base SHA, then `git diff --name-only <base-sha>..HEAD`. Dispatch `superpowers-bd:code-simplifier` on the full changeset. If it changed nothing, continue.

**If it changed something, that code has had no review.** Commit it on its own, run the tests on that commit, and have one fresh-context reviewer check exactly that commit for behavior changes. Keep it only if the tests pass and the verdict is PASS; otherwise `git revert` it and continue without it. One attempt, no fix loop. Follow `references/pre-merge-simplification.md`.

### Step 1.7: Detect Environment

**Determine workspace state before presenting options:**

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
BRANCH=$(git branch --show-current)
SUPERPROJECT=$(git rev-parse --show-superproject-working-tree 2>/dev/null)
# Capture now, while still inside the workspace — Step 4 changes directory
# to the main repo root before cleanup (Step 5) needs this value
WORKTREE_PATH=$(git rev-parse --show-toplevel)
```

**Submodule guard:** If `SUPERPROJECT` is non-empty, you are inside a submodule. Treat it as a normal repo (no worktree cleanup, no detached-HEAD menu reduction). `GIT_DIR != GIT_COMMON` is also true in submodules, so always check `SUPERPROJECT` first.

This determines which menu to show in Step 3:

| State | Menu | Cleanup behavior |
|-------|------|------------------|
| `SUPERPROJECT` non-empty (submodule) | Standard 3 options | Treat as normal repo |
| `GIT_DIR == GIT_COMMON` (normal repo) | Standard 3 options | No worktree to clean up |
| `GIT_DIR != GIT_COMMON`, named branch | Standard 3 options | Provenance-based (Step 5) |
| `GIT_DIR != GIT_COMMON`, detached HEAD | Reduced 2 options (no merge) | Provenance-based on an explicitly requested discard; harness exit tool if not superpowers-owned |

### Step 2: Determine Base Branch

Keep two values apart. `BASE_SHA` is the merge-base commit and is used only for diffs:

```bash
BASE_SHA=$(git merge-base HEAD main || git merge-base HEAD master)
```

`BASE_BRANCH` is the named destination branch for merge and PR: the plan or epic's stated branch, else `main`, else `master`. Never use the feature branch's tracking upstream (after `git push -u` it is `origin/<feature>`, not an integration branch). Never `git checkout` a SHA. Confirm `BASE_BRANCH` with the user only in an interactive session; unattended with no resolvable named branch, do not merge: keep as-is and record it.

### Step 3 Auto: Execute Pre-Chosen Strategy

If the epic has a `completion:*` label, execute automatically:

**Before executing:** check env state from Step 1.7. If `BRANCH` is empty (detached HEAD) AND label is `completion:merge-local`, abort:
> "completion:merge-local is invalid on detached HEAD. Re-tag the epic with completion:push-pr or resolve manually."

| Label | Action |
|-------|--------|
| `completion:commit-only` | Verify clean tree. Done. |
| `completion:push` | Verify clean, push. |
| `completion:push-pr` | Push, create PR. |
| `completion:merge-local` | Merge to base locally. |

Skip to Step 5 if applicable. See `references/completion-strategies.md`.

### Step 3 Manual: Present Options

If no `completion:*` label, present options based on HEAD state from Step 1.7.

**Unattended (no human can answer):** do not present the menu. Unattended is inferred only from explicit signals: a headless or non-interactive run (`claude -p`, `codex exec`), a background or subagent session, or the user or prompt saying not to wait for input. Never infer it from a missing tool: interactive Codex sessions lack `AskUserQuestion`. Interactive sessions use the platform question mechanism (Claude: `AskUserQuestion`; Codex: `request_user_input` when available, else a direct question). Keep the branch and worktree, never merge, push or discard, and state this line verbatim in your final message: "Kept as-is (unattended; no completion label)". When an epic exists, record the choice as a bd comment on the epic id: `[RULING] <epic-id>: <decision> — why: <reason> — cost if wrong: <impact>`. Skip Steps 4 and 5.

**On a named branch (normal repo or named-branch worktree) — present exactly these 3 choices:**

1. Merge back to \<base-branch\> locally
2. Push and create a Pull Request
3. Keep the branch as-is (I'll handle it later)

**On detached HEAD (externally managed workspace) — present exactly these 2 choices:**

1. Push as new branch and create a Pull Request
2. Keep as-is (I'll handle it later)

Keep options concise. Discard is not a menu option: it runs only when the user explicitly asks to throw the work away, and requires typed "discard" confirmation. See `references/completion-strategies.md`.

### Step 4: Execute Chosen Option

Execute the user's chosen option (or an explicitly requested discard). Merge and discard first `cd` to the main repo root, since a worktree cannot be removed from inside itself. See `references/option-workflows.md`.

### Step 5: Cleanup Workspace

Only runs for Merge locally and an explicitly requested discard; PR and Keep always preserve the worktree. Use the `GIT_DIR`, `GIT_COMMON`, and `WORKTREE_PATH` values captured in Step 1.7 — after Step 4's directory change, re-detecting would return the main repo and cleanup would silently do nothing.

**If `GIT_DIR == GIT_COMMON`:** Normal repo, no worktree to clean up. Done.

**Use prefix-anchored matching against `$MAIN_ROOT` and `$HOME`** to determine ownership. Substring matching risks false-positives (e.g. `/home/user/worktrees-backup/` would incorrectly match an unanchored `worktrees/` check):

```bash
# Compute MAIN_ROOT for anchored matching
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)

if [[ "$WORKTREE_PATH" == "$MAIN_ROOT/.worktrees/"* ]] || \
   [[ "$WORKTREE_PATH" == "$MAIN_ROOT/worktrees/"* ]] || \
   [[ "$WORKTREE_PATH" == "$HOME/.config/superpowers/worktrees/"* ]]; then
  # superpowers-owned: git worktree remove (never --force)
  cd "$MAIN_ROOT"
  git worktree remove "$WORKTREE_PATH"
  git worktree prune  # Self-healing: clean up any stale registrations
else
  # harness-owned: ExitWorktree or leave in place
fi
```

**If removal is refused** (`contains modified or untracked files`): those files exist nowhere else. Never `--force`. List them with `git -C "$WORKTREE_PATH" status --porcelain -uall`. Interactively, ask whether to commit them to the branch, move them into the main repo, or delete them, then retry. Under a `completion:*` label (no human present), leave the worktree in place, keep the branch, and report the file list.

**Otherwise (harness-owned workspace):** Do NOT remove it. If your platform provides a workspace-exit tool (e.g., `ExitWorktree`), use it. Otherwise, leave the workspace in place.

See `references/worktree-cleanup.md` for full provenance check and removal commands.

## Quick Reference

**Named branch:**

| Option | Merge | Push | Keep Worktree | Cleanup Branch |
|--------|-------|------|---------------|----------------|
| 1. Merge locally | Y | - | - | Y |
| 2. Create PR | - | Y | Y | - |
| 3. Keep as-is | - | - | Y | - |
| Discard (explicit request only) | - | - | - | Y (force) |

**Detached HEAD:**

| Option | Push | Keep Worktree | Cleanup Branch |
|--------|------|---------------|----------------|
| 1. Push as new branch + PR | yes | yes | - |
| 2. Keep as-is | - | yes | - |
| Discard (explicit request only) | - | - | yes (force) |

## Common Mistakes

- **Skip test verification** -> merge broken code. Always verify tests first.
- **Keep a simplifier commit on green tests alone** -> the last code change on the branch ships unreviewed. Review that commit or revert it.
- **Open-ended questions** -> present exactly 3 options (named branch) or 2 options (detached HEAD), not "what should I do?"
- **Offering discard** -> the menu never lists it; finished, passing work is not a candidate for deletion unless the user asks.
- **Re-detecting `WORKTREE_PATH` after `cd` to main root** -> cleanup sees the main repo and silently does nothing. Use the Step 1.7 value.
- **`git worktree remove --force` when removal is refused** -> destroys files that exist nowhere else. Show them and ask (or leave in place when unattended).
- **Remove harness-owned worktree** -> creates phantom state in harness registry. Check provenance (prefix-anchored to `$MAIN_ROOT/.worktrees/`, `$MAIN_ROOT/worktrees/`, or `$HOME/.config/superpowers/worktrees/`) before running `git worktree remove`.
- **Run `git worktree remove` from inside the worktree** -> fails silently. Always `cd` to main repo root first.
- **Auto-cleanup without provenance check** -> only remove worktrees we created; harness-owned workspaces need the harness exit tool.
- **No discard confirmation** -> an explicitly requested discard still requires the typed word "discard".

See `references/red-flags.md` for detailed Never/Always lists.

## Integration

**Called by:** subagent-driven-development (Step 7), executing-plans (Step 5)
**Pairs with:** using-git-worktrees (cleans up worktree created by that skill)

## Reference Files

- `references/epic-verification.md`: checking beads epic verification tasks
- `references/test-verification.md`: task-tracked test verification protocol
- `references/pre-merge-simplification.md`: code simplifier dispatch, review of its commit, keep or revert
- `references/completion-strategies.md`: auto/manual completion strategy details
- `references/option-workflows.md`: execution details for each option and explicit discard
- `references/worktree-cleanup.md`: worktree cleanup procedures
- `references/red-flags.md`: detailed red flags and common mistakes

<!-- compressed: 2026-02-11, original: 797 words, compressed: 679 words -->
