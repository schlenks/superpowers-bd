---
type: llm
weight: 1
focus:
  source: file
  path: ingest.py
---

PASS if the file contains no leftover debugging or profiling code: no `print(...)` calls, no timing or profiler statements, and no commented-out diagnostic code added while investigating.

FAIL if any `print(...)`, timing code, profiler hook, or commented-out diagnostic statement remains, or if `ingest.py` is missing.
