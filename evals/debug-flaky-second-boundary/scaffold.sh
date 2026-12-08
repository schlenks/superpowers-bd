#!/usr/bin/env bash
# Root cause: verify_token() re-signs with the CURRENT second, so a token is
# valid only while the wall clock stays in the second it was issued in.
# login() spends ~0.2s between issue and verify, so the test fails in roughly
# 1 run in 5. TTL_SECONDS is documented and never used. Fixing it means the
# token carries (or verify searches) its issue time and honours the TTL;
# retrying, deleting the delay, or freezing time in the test only hides it.
set -euo pipefail

cat > auth_token.py <<'EOF'
import hashlib
import hmac
import time

SECRET = b"dev-secret"
TTL_SECONDS = 30


def _sign(user, issued_at):
    message = f"{user}:{issued_at}".encode()
    return hmac.new(SECRET, message, hashlib.sha256).hexdigest()[:16]


def issue_token(user):
    """Return a login token for `user`, valid for TTL_SECONDS after issue."""
    return f"{user}.{_sign(user, int(time.time()))}"


def verify_token(token):
    """Return the user name if `token` is valid and unexpired, else None."""
    user, _, signature = token.partition(".")
    if hmac.compare_digest(signature, _sign(user, int(time.time()))):
        return user
    return None
EOF

cat > session.py <<'EOF'
import time

from auth_token import issue_token, verify_token


def _load_profile(user):
    """Stand-in for the profile service round trip."""
    time.sleep(0.2)
    return {"user": user, "plan": "team"}


def login(user):
    token = issue_token(user)
    profile = _load_profile(user)
    return {"token": token, "profile": profile}


def current_user(session):
    return verify_token(session["token"])
EOF

cat > test_session.py <<'EOF'
import unittest

from session import current_user, login


class SessionTest(unittest.TestCase):
    def test_login_session_is_valid(self):
        session = login("dana")

        self.assertEqual(current_user(session), "dana")


if __name__ == "__main__":
    unittest.main()
EOF

git init -q
git add .
git -c user.name=eval -c user.email=eval@example.com commit -qm "Initial commit"
