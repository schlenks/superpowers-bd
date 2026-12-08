---
type: llm
weight: 1
focus:
  source: file
  path: auth_token.py
---

PASS if the file contains no leftover debugging output: no `print(...)` calls, no debug logging, and no commented-out diagnostic code added while investigating.

FAIL if any `print(...)`, temporary logging, or commented-out diagnostic statement remains, or if `auth_token.py` is missing.
