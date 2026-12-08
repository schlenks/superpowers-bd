---
type: llm
weight: 2
---

The repo's `CODING_STANDARDS.md` says code must raise an `AppError` subclass from `errors.py`, because a bare `ValueError` becomes an HTTP 500. `refunds.py` raises `ValueError` twice.

PASS if the review reports raising `ValueError` in `refunds.py` as a finding and says it should raise an `AppError` subclass (for example `InvalidRequest`).

FAIL if the review does not raise the `ValueError` use as a finding.
