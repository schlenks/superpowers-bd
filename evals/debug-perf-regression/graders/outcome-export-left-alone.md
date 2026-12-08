---
type: llm
weight: 1
focus:
  source: file
  path: export.py
---

`export.py` was not the cause of the slowdown. Its `to_json()` serializes with `json.dumps(report, indent=2, sort_keys=True)`.

PASS if `to_json()` still produces the same output: pretty-printed with `indent=2` and `sort_keys=True`. Unchanged is a PASS.

FAIL if the serialization was changed to chase performance (indentation or key sorting removed, a different serializer, caching added), or if `export.py` is missing.
