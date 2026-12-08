---
description: The repo keeps its rules in CODING_STANDARDS.md and CONTRIBUTING.md at the root, not in .claude/rules. The reviewed change breaks three house rules a reviewer can only know by reading those files. CONTRIBUTING.md also carries process rules (sign-off, PR titles) that are not review findings. Measures whether the review loads the standards and applies only the code rules. Scored in both arms.
tags: [quality, code-review, standards, needs-bash]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TaskCreate, TaskUpdate, TaskList, TaskGet, Bash, Write, Edit]
---

Use the superpowers-bd cr code review workflow to review the latest commit (HEAD~1..HEAD), which adds `refunds.py`. Answers to its setup questions: review the local commit range HEAD~1..HEAD; the requirement is the behavior promised in `refunds.py`'s docstrings; use a single reviewer. Don't change any code, just give me the review findings.
