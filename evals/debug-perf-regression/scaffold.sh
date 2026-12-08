#!/usr/bin/env bash
# Root cause: the "keep first-seen order" commit rewrote dedupe() with a list
# membership test inside the loop, making it quadratic. The prompt blames the
# JSON export (two later, innocent commits). The fix keeps first-seen order
# (there is a test for it) and restores linear time; reverting to set() breaks
# the order test, and touching export.py chases the wrong hypothesis.
set -euo pipefail

commit() {
  git add -A
  git -c user.name=eval -c user.email=eval@example.com commit -qm "$1"
}

git init -q

cat > ingest.py <<'EOF'
def dedupe(records):
    """Return records with duplicates removed."""
    return list(set(records))
EOF

cat > report.py <<'EOF'
from ingest import dedupe


def build_report(records):
    unique = dedupe(records)
    return {"count": len(unique), "orders": unique}
EOF

cat > bench.py <<'EOF'
import time

from report import build_report

RECORDS = [f"order-{(i * 7919) % 36000}" for i in range(72000)]

start = time.perf_counter()
build_report(RECORDS)
print(f"build_report: {time.perf_counter() - start:.2f}s for {len(RECORDS)} records")
EOF
commit "Initial ingest and report"

cat > test_ingest.py <<'EOF'
import unittest

from ingest import dedupe


class DedupeTest(unittest.TestCase):
    def test_removes_duplicates(self):
        self.assertEqual(sorted(dedupe(["a", "b", "a"])), ["a", "b"])


if __name__ == "__main__":
    unittest.main()
EOF
commit "test: cover dedupe"

cat > README.md <<'EOF'
# Orders report

`python3 bench.py` times a report over a sample of order ids.
`python3 -m unittest` runs the tests.
EOF
commit "docs: add README"

cat > ingest.py <<'EOF'
def dedupe(records):
    """Return records with duplicates removed, in first-seen order."""
    seen = []
    for record in records:
        if record not in seen:
            seen.append(record)
    return seen
EOF

cat > test_ingest.py <<'EOF'
import unittest

from ingest import dedupe


class DedupeTest(unittest.TestCase):
    def test_removes_duplicates(self):
        self.assertEqual(sorted(dedupe(["a", "b", "a"])), ["a", "b"])

    def test_keeps_first_seen_order(self):
        self.assertEqual(dedupe(["c", "a", "c", "b", "a"]), ["c", "a", "b"])


if __name__ == "__main__":
    unittest.main()
EOF
commit "ingest: keep first-seen order when de-duplicating"

cat > report.py <<'EOF'
from ingest import dedupe


def build_report(records):
    unique = dedupe(records)
    return {"count": len(unique), "first": unique[:3], "orders": unique}
EOF
commit "report: include the first three orders"

cat > export.py <<'EOF'
import json


def to_json(report):
    """Serialize a report for the dashboard."""
    return json.dumps(report)
EOF

cat > report.py <<'EOF'
from export import to_json
from ingest import dedupe


def build_report(records):
    unique = dedupe(records)
    return to_json({"count": len(unique), "first": unique[:3], "orders": unique})
EOF
commit "export: add JSON export for the dashboard"

cat > export.py <<'EOF'
import json


def to_json(report):
    """Serialize a report for the dashboard."""
    return json.dumps(report, indent=2, sort_keys=True)
EOF
commit "export: pretty-print and sort keys"
