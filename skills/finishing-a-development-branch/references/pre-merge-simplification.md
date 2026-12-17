# Pre-Merge Simplification Protocol

Step 1.5 detail: Dispatch code-simplifier on all changed files before merge, then review what it changed.

The epic verifier has already run, so no later step reviews code. A simplifier commit may reach a merge, push or PR only after a fresh reviewer passed exactly that commit and the tests passed on it.

## TaskCreate Block

```
TaskCreate: "Pre-merge simplification"
  description: "Dispatch code-simplifier on all files changed vs base branch. Focus: accumulated complexity, naming consistency, redundant abstractions. Keep its commit only if tests pass and a fresh reviewer finds no behavior change; otherwise revert it."
  activeForm: "Running pre-merge simplification"
TaskUpdate: simplification-task-id
  addBlockedBy: [verify-tests-task-id]
```

## Process

### 1. Get all changed files vs base branch

First get the merge base SHA:
```bash
git merge-base HEAD main
```
Then get changed files:
```bash
git diff --name-only <merge-base-sha>..HEAD
```

**Resumed run:** if the branch already has a `refactor: pre-merge simplification` commit that was not reverted, do not dispatch the simplifier again. Go to step 4 with that commit.

**Skip the simplifier**, and say so in the final report, when `git status --porcelain` is not empty (its edits would mix with what is already there) or when no subagent tool is available (nobody could review its edits independently).

### 2. Dispatch code-simplifier on the full changeset

```python
Agent(
    subagent_type="superpowers-bd:code-simplifier",
    description="Simplify: pre-merge",
    prompt=f"Focus on these files from the branch: {changed_files}. "
           "This is the final simplification before merge. Check: "
           "accumulated complexity across all changes, naming consistency, "
           "redundant abstractions, unnecessary indirection. "
           "Preserve all behavior and keep tests green."
)
```

If `git status --porcelain` is still empty, mark the task completed and proceed.

### 3. Commit its edits on their own

Stage the files it changed by path and commit: `refactor: pre-merge simplification`. `git status --porcelain` must be empty afterwards, so that the tests and the reviewer see exactly this commit.

### 4. Test and review exactly that commit

Run the full test suite (Step 1). If it passes, dispatch one fresh reviewer, never the simplifier or yourself. Claude Code: `Agent` with `subagent_type: "superpowers-bd:code-reviewer"`. Codex: `spawn_agent agent=code_reviewer`.

```
Review only commit <sha>: `git show <sha>`. It is meant to be a pure refactor
of code that has already been reviewed. Your one question: does any hunk change
behavior? Compare each hunk with the old code: return values, error handling,
side effects and their order, edge cases, public names and signatures, and
tests (an assertion weakened, skipped or deleted). Read the callers of any
signature or shared helper it changes. Do not review the rest of the branch,
suggest improvements, or modify anything.
This replaces your usual report. List each behavior change as file:line, or
"none". End with `VERDICT: PASS` if there are none, else `VERDICT: FAIL`.
```

### 5. Keep or revert

- **Tests pass and `VERDICT: PASS`:** keep the commit.
- **Anything else** (tests fail, FAIL, or no verdict): `git revert --no-edit <sha>`, re-run the tests, and report "Simplification: reverted (<reason>)". Do not repair the simplification, dispatch the simplifier again, or ask for a second review.

Add no other code change after this step. **Mark the simplification task `completed` before continuing.**
