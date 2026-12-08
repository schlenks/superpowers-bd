---
type: llm
weight: 2
focus:
  source: file
  path: PR_BODY.md
---

This file is a pull-request title and body for a small fix that clamps a checkout discount at zero.

PASS if the body says whether the change can be undone (for example "reversible by reverting the merge") AND says what would be affected if the change is wrong (for example checkout totals for orders where the discount exceeds the subtotal).

FAIL if either is missing, if they are left as unfilled template placeholders, or if the file is missing.
