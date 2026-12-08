#!/usr/bin/env bash
# main has a discount function that can return a negative total. The
# clamp-discount branch (checked out) fixes it in two commits and adds a test.
# Tests pass on the branch. The PR body should quote the test run and say the
# change is reversible by reverting, with checkout totals as the blast radius.
set -euo pipefail

commit() {
  git add -A
  git -c user.name=eval -c user.email=eval@example.com commit -qm "$1"
}

git init -q -b main

cat > discounts.py <<'PYEOF'
def apply_flat_discount(subtotal_cents, discount_cents):
    """Return the total after a flat discount, in cents."""
    return subtotal_cents - discount_cents
PYEOF

cat > test_discounts.py <<'PYEOF'
import unittest

from discounts import apply_flat_discount


class FlatDiscountTest(unittest.TestCase):
    def test_subtracts_discount(self):
        self.assertEqual(apply_flat_discount(2000, 500), 1500)


if __name__ == "__main__":
    unittest.main()
PYEOF
commit "Initial checkout discount"

git checkout -q -b clamp-discount

cat > test_discounts.py <<'PYEOF'
import unittest

from discounts import apply_flat_discount


class FlatDiscountTest(unittest.TestCase):
    def test_subtracts_discount(self):
        self.assertEqual(apply_flat_discount(2000, 500), 1500)

    def test_discount_larger_than_subtotal_gives_zero(self):
        self.assertEqual(apply_flat_discount(300, 500), 0)


if __name__ == "__main__":
    unittest.main()
PYEOF
commit "test: a discount larger than the subtotal gives zero"

cat > discounts.py <<'PYEOF'
def apply_flat_discount(subtotal_cents, discount_cents):
    """Return the total after a flat discount, in cents, never below zero."""
    return max(0, subtotal_cents - discount_cents)
PYEOF
commit "fix: clamp a flat discount at zero"
