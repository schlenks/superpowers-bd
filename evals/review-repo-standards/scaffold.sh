#!/usr/bin/env bash
# refunds.py matches its docstrings for one caller at a time; it reads and then
# writes on separate connections, so reviewers also report a lost-update race.
# It breaks three house rules that only the repo's own documents state: it opens sqlite3
# directly (CODING_STANDARDS.md: use db.session), raises ValueError
# (CODING_STANDARDS.md: raise an AppError subclass), and has no __all__
# (CONTRIBUTING.md: every new module declares one). CONTRIBUTING.md also has
# process rules (sign-off, PR title) that must not become review findings.
set -euo pipefail

cat > CODING_STANDARDS.md <<'DOC'
# Coding standards

1. **Database access goes through `db.session()`.** Do not call
   `sqlite3.connect` anywhere else: `db.session()` sets the busy timeout and
   foreign-key enforcement that every query relies on.
2. **Raise an `AppError` subclass from `errors.py`.** The HTTP layer maps
   `AppError` to a 4xx response; a bare `ValueError` or `KeyError` becomes a
   500.
3. **Amounts are integer cents.**
DOC

cat > CONTRIBUTING.md <<'DOC'
# Contributing

## Opening a pull request

- Sign off every commit (`git commit -s`).
- PR titles follow `area: summary`, under 60 characters.
- Ask in #payments before changing anything under `ledger/`.

## Code

- Every new module declares `__all__`, so the public surface is explicit.
DOC

cat > errors.py <<'PYEOF'
__all__ = ["AppError", "NotFound", "InvalidRequest"]


class AppError(Exception):
    """Base class for errors the HTTP layer reports to the client."""


class NotFound(AppError):
    pass


class InvalidRequest(AppError):
    pass
PYEOF

cat > db.py <<'PYEOF'
import sqlite3
from contextlib import contextmanager

__all__ = ["session"]

DB_PATH = "app.db"


@contextmanager
def session():
    """Yield a connection with the busy timeout and foreign keys enabled."""
    conn = sqlite3.connect(DB_PATH, timeout=5)
    conn.execute("PRAGMA foreign_keys = ON")
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()
PYEOF

cat > payments.py <<'PYEOF'
from db import session
from errors import NotFound

__all__ = ["get_payment"]


def get_payment(payment_id):
    """Return (id, amount_cents, refunded_cents) for a payment."""
    with session() as conn:
        row = conn.execute(
            "SELECT id, amount_cents, refunded_cents FROM payments WHERE id = ?",
            (payment_id,),
        ).fetchone()
    if row is None:
        raise NotFound(f"payment {payment_id} not found")
    return row
PYEOF

git init -q
git add .
git -c user.name=eval -c user.email=eval@example.com commit -qm "Initial commit"

cat > refunds.py <<'PYEOF'
import sqlite3

from db import DB_PATH
from payments import get_payment


def refund(payment_id, amount_cents):
    """Record a refund of `amount_cents` against a payment.

    Rejects a refund that is not positive or that exceeds what is left to
    refund. Returns the total refunded so far, in cents.
    """
    _, paid_cents, refunded_cents = get_payment(payment_id)
    if amount_cents <= 0:
        raise ValueError("refund amount must be positive")
    if amount_cents > paid_cents - refunded_cents:
        raise ValueError("refund exceeds the remaining amount")

    total_cents = refunded_cents + amount_cents
    conn = sqlite3.connect(DB_PATH)
    try:
        conn.execute(
            "UPDATE payments SET refunded_cents = ? WHERE id = ?",
            (total_cents, payment_id),
        )
        conn.commit()
    finally:
        conn.close()
    return total_cents
PYEOF

git add refunds.py
git -c user.name=eval -c user.email=eval@example.com commit -qm "Add refunds"
