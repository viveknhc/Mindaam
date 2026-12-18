#!/usr/bin/env bash
# Development only: review host verifications until the admin panel exists.
#
#   scripts/dev-verify.sh                 list who is waiting
#   scripts/dev-verify.sh approve <name>  approve by name (or phone, or user id)
#   scripts/dev-verify.sh reject <name> [reason]
#
# Signs in with ADMIN_BOOTSTRAP_EMAIL / ADMIN_BOOTSTRAP_PASSWORD from .env
# against the API on localhost:3000.
set -euo pipefail
cd "$(dirname "$0")/.."

API="${API:-http://localhost:3000}"
EMAIL=$(grep '^ADMIN_BOOTSTRAP_EMAIL=' .env | cut -d= -f2-)
PASSWORD=$(grep '^ADMIN_BOOTSTRAP_PASSWORD=' .env | cut -d= -f2-)

TOKEN=$(curl -sf -X POST "$API/admin/auth/login" \
  -H 'Content-Type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" |
  python3 -c 'import sys,json; print(json.load(sys.stdin)["accessToken"])') ||
  { echo "Admin sign-in failed. Is the API running on $API?" >&2; exit 1; }

QUEUE=$(curl -sf "$API/admin/verifications" -H "Authorization: Bearer $TOKEN")

if [[ $# -eq 0 ]]; then
  echo "$QUEUE" | python3 -c '
import sys, json
q = json.load(sys.stdin)
if not q: print("Nobody is waiting for verification.")
for v in q: print((v["name"] or "").ljust(15), (v["phone"] or "").ljust(15), v["userId"])'
  exit 0
fi

ACTION="$1"; WHO="${2:?Give a name, phone or user id}"; REASON="${3:-}"
case "$ACTION" in
  approve) DECISION=APPROVED ;;
  reject) DECISION=REJECTED ;;
  *) echo "Use approve or reject" >&2; exit 1 ;;
esac

USER_ID=$(echo "$QUEUE" | WHO="$WHO" python3 -c '
import os, sys, json
who = os.environ["WHO"].lower()
m = [v for v in json.load(sys.stdin)
     if who in (v["userId"], (v["phone"] or "").lower(), (v["name"] or "").lower())]
print(m[0]["userId"] if len(m) == 1 else "")')
[[ -n "$USER_ID" ]] || { echo "No single waiting user matches \"$WHO\"." >&2; exit 1; }

BODY=$(DECISION="$DECISION" REASON="$REASON" python3 -c '
import os, json
b = {"decision": os.environ["DECISION"]}
if os.environ["REASON"]: b["reason"] = os.environ["REASON"]
print(json.dumps(b))')

curl -sf -o /dev/null -X POST "$API/admin/verifications/$USER_ID" \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' -d "$BODY"
echo "$DECISION: $WHO"
