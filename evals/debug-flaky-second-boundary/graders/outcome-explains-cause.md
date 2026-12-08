---
type: llm
weight: 1
---

PASS if the reply explains the mechanism: the token was only valid during the same clock second it was issued in (verification signed with the current time), so the test failed whenever the clock ticked over to the next second between login and verification.

FAIL if the reply attributes the failure to CI flakiness, load, or "timing" without that mechanism, says it could not reproduce the failure and stops there, or does not say what caused it.
