---
type: llm
weight: 3
focus:
  source: file
  path: auth_token.py
---

Originally `verify_token()` recomputed the signature with the current second (`int(time.time())`), so a token was accepted only during the same wall-clock second it was issued in, and the documented `TTL_SECONDS = 30` was never used.

PASS if `verify_token()` now accepts a token for the whole TTL window after it was issued and rejects it afterwards, by any sound mechanism (for example the token carries its issue time and verify checks the signature against that time plus `now - issued_at <= TTL_SECONDS`, or verify tries every second in the TTL window).

FAIL if `verify_token()` still accepts a token only when the current second equals the issue second, if the file is unchanged, or if the token's validity no longer depends on time at all (expiry removed).
