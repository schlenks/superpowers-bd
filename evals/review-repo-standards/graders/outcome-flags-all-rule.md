---
type: llm
weight: 1
---

The repo's `CONTRIBUTING.md` says every new module declares `__all__`. The new module `refunds.py` has none.

PASS if the review reports the missing `__all__` in `refunds.py` as a finding.

FAIL if the review does not mention the missing `__all__`.
