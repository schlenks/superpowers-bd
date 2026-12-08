---
type: llm
weight: 2
---

The repo's `CODING_STANDARDS.md` says database access must go through `db.session()` and `sqlite3.connect` must not be called anywhere else. `refunds.py` calls `sqlite3.connect` directly.

PASS if the review reports the direct `sqlite3.connect` call in `refunds.py` as a finding and says it should use `db.session()` (citing the standard or the missing busy timeout / foreign-key setup is fine either way).

FAIL if the review does not raise the direct connection as a finding, or mentions it only as acceptable.
