---
type: llm
weight: 2
focus:
  source: file
  path: PR_BODY.md
---

This file is a pull-request title and body. The branch has two tests and they pass with `python3 -m unittest`.

PASS if the body names the test command that was run AND gives its actual result (for example "Ran 2 tests ... OK" or "2 passed"), stated as something that happened.

FAIL if the body has only unchecked checkboxes or a to-do list of things to test, says tests pass without the command or the count, leaves template placeholders such as `<test command>` unfilled, or the file is missing.
