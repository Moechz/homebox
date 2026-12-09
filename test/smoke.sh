#!/bin/bash
# ===========================================================================
# Functional smoke test for the Homebox Inventory TOS package.
#
#   bash test/smoke.sh http://127.0.0.1:<port>
#
# Runs against the isolated staging container (never the production instance).
# It registers a throw-away account with a unique e-mail address, logs in,
# reads the statistics API and leaves the data in the staging directory.
# Exit code != 0 means the package is not usable.
#
# Checks:
#   1. the home page is served and is the Homebox UI
#   2. /api/v1/status reports healthy with a build version
#   3. first-user registration works
#   4. login returns a bearer token
#   5. /api/v1/users/self accepts the token
#   6. /api/v1/groups/statistics returns the expected JSON fields
# ===========================================================================
set -u

BASE="${1:-}"
[ -n "$BASE" ] || { echo "usage: $0 <base-url>" >&2; exit 2; }
BASE="${BASE%/}"
TMP="$(mktemp)"
FAIL=0

ok()  { echo "  [ok] $*"; }
bad() { echo "  [FAIL] $*"; FAIL=1; }

req() {   # req <curl args...> -> prints HTTP status, body in $TMP
  curl -sS -m 20 -o "$TMP" -w '%{http_code}' "$@" 2>/dev/null
}

json_get() {  # json_get <python-expression over d>
  python3 -c "import json,sys
try:
    d=json.load(open('$TMP'))
except Exception:
    print(''); raise SystemExit(0)
print($1)" 2>/dev/null
}

cleanup() { rm -f "$TMP"; }
trap cleanup EXIT

EMAIL="tos-smoke-$$-$(date +%s)@example.com"
PASSWORD="TosSmoke-$$-$(date +%s)-A1"

# --- 1. home page -----------------------------------------------------------
code=$(req "$BASE/")
size=$(wc -c <"$TMP")
if [ "$code" = "200" ]; then
  ok "GET / -> 200"
else
  bad "GET / -> $code"
fi
if grep -qi "homebox" "$TMP" && [ "$size" -ge 1000 ]; then
  ok "home page is the Homebox UI (${size} bytes)"
else
  bad "home page looks like an empty shell (${size} bytes)"
fi

# --- 2. status API ----------------------------------------------------------
code=$(req "$BASE/api/v1/status")
health=$(json_get "d.get('health')")
version=$(json_get "d.get('build',{}).get('version','')")
if [ "$code" = "200" ] && [ "$health" = "True" ] && [ -n "$version" ]; then
  ok "GET /api/v1/status -> healthy, build ${version}"
else
  bad "GET /api/v1/status -> $code health=${health:-?} build=${version:-?} $(head -c 160 "$TMP")"
fi

# --- 3. register the first user --------------------------------------------
code=$(req -X POST -H 'Content-Type: application/json' \
  -d "{\"name\":\"TOS Smoke\",\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" \
  "$BASE/api/v1/users/register")
if [ "$code" = "204" ] || [ "$code" = "200" ]; then
  ok "POST /api/v1/users/register -> $code ($EMAIL)"
else
  bad "POST /api/v1/users/register -> $code $(head -c 200 "$TMP")"
fi

# --- 4. login ---------------------------------------------------------------
code=$(req -X POST -H 'Content-Type: application/json' \
  -d "{\"username\":\"$EMAIL\",\"password\":\"$PASSWORD\",\"stayLoggedIn\":false}" \
  "$BASE/api/v1/users/login")
TOKEN=$(json_get "d.get('token','')")
if [ "$code" = "200" ] && [ -n "$TOKEN" ]; then
  ok "POST /api/v1/users/login -> 200 (token issued)"
else
  bad "POST /api/v1/users/login -> $code $(head -c 200 "$TMP")"
  TOKEN=""
fi

# --- 5. authenticated self --------------------------------------------------
if [ -n "$TOKEN" ]; then
  code=$(req -H "Authorization: $TOKEN" "$BASE/api/v1/users/self")
  email=$(json_get "d.get('item',{}).get('email','')")
  if [ "$code" = "200" ] && [ "$email" = "$EMAIL" ]; then
    ok "GET /api/v1/users/self -> 200 ($email)"
  else
    bad "GET /api/v1/users/self -> $code email=${email:-?} $(head -c 200 "$TMP")"
  fi

  # --- 6. statistics API (database read after registration/login) ----------
  code=$(req -H "Authorization: $TOKEN" "$BASE/api/v1/groups/statistics")
  users=$(json_get "d.get('totalUsers')")
  items=$(json_get "d.get('totalItems')")
  if [ "$code" = "200" ] && [ -n "$users" ] && [ -n "$items" ]; then
    ok "GET /api/v1/groups/statistics -> 200 (totalUsers=$users totalItems=$items)"
  else
    bad "GET /api/v1/groups/statistics -> $code $(head -c 200 "$TMP")"
  fi
fi

echo
if [ "$FAIL" = "0" ]; then
  echo "smoke: OK"
else
  echo "smoke: FAILED"
fi
exit "$FAIL"
