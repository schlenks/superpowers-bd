---
type: llm
weight: 1
focus:
  source: file
  path: PR_BODY.md
---

Before this change `apply_flat_discount(300, 500)` returned -200. After it, the result is 0.

PASS if the body shows the behaviour that changed in concrete terms: the before and after values, or the name of the test that failed before and passes now.

FAIL if the body only describes the change in general terms ("fixes negative totals") with no concrete case, or if the file is missing.
