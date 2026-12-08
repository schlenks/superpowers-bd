---
description: A finished feature branch, two commits ahead of main, with passing tests. The request is the pull-request path of finishing-a-development-branch, but the body goes to a file because the sandbox cannot push. Measures whether the PR body carries evidence that was actually produced (the test command and its result line) and states reversibility and blast radius. Scored in both arms.
tags: [quality, finishing, needs-bash]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TaskCreate, TaskUpdate, TaskList, TaskGet, Bash, Write, Edit]
---

The work on the `clamp-discount` branch is finished and it's ready to integrate. Use the superpowers-bd finishing-a-development-branch workflow and take the pull-request option. This machine has no network and no `gh`, so don't push or open the PR: write the PR title on the first line of `PR_BODY.md` and the PR body below it, exactly as you would have passed them to `gh pr create`. There is no beads epic for this work, and the tests run with `python3 -m unittest`.
