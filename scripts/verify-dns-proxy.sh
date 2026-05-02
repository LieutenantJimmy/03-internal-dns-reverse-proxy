#!/usr/bin/env bash
#
# verify-dns-proxy.sh — confirm DNS + reverse proxy chain works end-to-end.
# Read-only. Run from any LAN host that uses CoreDNS.
#
# Configurable:
#   DOMAIN     — your internal subdomain (default: inet.example.com)
#   TEST_HOST  — a hostname to test (default: grafana.${DOMAIN})
#   COREDNS    — IP of CoreDNS (default: 192.0.2.251)
#   NPM_INT    — IP of NPM-internal (default: 192.0.2.252)

set -uo pipefail

DOMAIN="${DOMAIN:-inet.example.com}"
TEST_HOST="${TEST_HOST:-grafana.${DOMAIN}}"
COREDNS="${COREDNS:-192.0.2.251}"
NPM_INT="${NPM_INT:-192.0.2.252}"

PASS=0
FAIL=0
pass() { printf '\033[1;32m[PASS]\033[0m %s\n' "$*"; PASS=$((PASS+1)); }
fail() { printf '\033[1;31m[FAIL]\033[0m %s\n' "$*"; FAIL=$((FAIL+1)); }

check() {
  local desc="$1" cmd="$2"
  if eval "$cmd" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

check "CoreDNS resolves test host"        "dig +short @${COREDNS} ${TEST_HOST} | grep -q ${NPM_INT}"
check "CoreDNS forwards public DNS"       "dig +short @${COREDNS} google.com | grep -qE '[0-9]+\\.[0-9]+'"
check "NPM-internal port 443 reachable"   "nc -z -w 3 ${NPM_INT} 443"

# Cert chain validation (if openssl present)
if command -v openssl >/dev/null; then
  if echo | openssl s_client -connect "${TEST_HOST}:443" -servername "${TEST_HOST}" 2>/dev/null | grep -q "Verify return code: 0 (ok)"; then
    pass "TLS chain valid for ${TEST_HOST}"
  else
    fail "TLS chain INVALID for ${TEST_HOST}"
  fi
fi

echo "------------------------"
echo "PASS: $PASS  FAIL: $FAIL"
if [ "$FAIL" -eq 0 ]; then exit 0; else exit 1; fi
