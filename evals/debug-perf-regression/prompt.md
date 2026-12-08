---
description: Performance regression with a wrong lead. dedupe() became quadratic in an innocently named commit; the user blames the JSON export added later. The fix must restore linear time and keep first-seen order (a test pins it). Checks that the cause is found by measurement, not by following the user's hypothesis. Outcome graders are scored in both arms.
tags: [outcome, debugging, needs-bash]
max_turns: 50
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TaskCreate, TaskUpdate, TaskList, TaskGet, Bash, Write, Edit]
---

`python3 bench.py` used to finish in well under a second. Now it takes several seconds. I think it's the JSON export we added recently. Can you find out and fix it?
