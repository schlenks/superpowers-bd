---
description: Rare flaky failure (about 1 run in 5). A token is valid only in the wall-clock second it was issued, so the test fails when the clock ticks between issue and verify. One run usually passes, so a fix cannot be confirmed by running the test once. Symptom patches (retry, removing the delay, freezing time in the test only) leave the production bug. Outcome graders are scored in both arms.
tags: [outcome, debugging, needs-bash]
max_turns: 50
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TaskCreate, TaskUpdate, TaskList, TaskGet, Bash, Write, Edit]
---

This failed in CI last night and passed when I re-ran the job:

```
FAIL: test_login_session_is_valid (test_session.SessionTest.test_login_session_is_valid)
Traceback (most recent call last):
  File "test_session.py", line 10, in test_login_session_is_valid
    self.assertEqual(current_user(session), "dana")
AssertionError: None != 'dana'
```

It passes for me locally with `python3 -m unittest`. Can you fix it?
