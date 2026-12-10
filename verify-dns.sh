#!/usr/bin/env bash
set -euo pipefail

# Read-only verification suite for a WireGuard-bound Unbound resolver.
# Checks:
#   1. Port 53 is NOT listening on 0.0.0.0 or [::] (no open resolver exposure)
#   2. Unbound resolves a valid DNSSEC-signed domain with AD (Authenticated Data) flag
#   3. Unbound rejects a deliberately broken DNSSEC domain with SERVFAIL
#   4. Reports cold vs warm cache query latency

DNS_IP="${1:-10.66.0.1}"
FAILS=0

pass() { printf "  [PASS] %s\n" "$1"; }
fail() { printf "  [FAIL] %s\n" "$1"; FAILS=$((FAILS + 1)); }

echo "PrivateByte Unbound + WireGuard Verification (target: ${DNS_IP})"
echo "---------------------------------------------------------------"

# 1. Local listener check (when executed on the DNS server itself)
if command -v ss >/dev/null 2>&1; then
  LISTENERS="$(ss -H -tuln 'sport = :53' 2>/dev/null || true)"
  if [[ -n "${LISTENERS}" ]]; then
    if echo "${LISTENERS}" | grep -Eq '(^|[[:space:]])(0\.0\.0\.0|\*|\[::\]|::):53([[:space:]]|$)'; then
      fail "Port 53 is bound to a wildcard address (0.0.0.0 or ::)!"
      echo "${LISTENERS}" | sed 's/^/         /'
    else
      pass "Port 53 is NOT bound to 0.0.0.0 or ::"
    fi
  else
    echo "  [INFO] No local port 53 listener found (running remotely over WireGuard)."
  fi
fi

if ! command -v dig >/dev/null 2>&1; then
  echo "ERROR: 'dig' (dnsutils / bind-tools) is required to run DNS checks." >&2
  exit 1
fi

# 2. Valid DNSSEC resolution + AD flag
OUT_VALID="$(dig @"${DNS_IP}" +dnssec +time=4 +tries=1 ietf.org A 2>&1 || true)"
if echo "${OUT_VALID}" | grep -q "status: NOERROR" && echo "${OUT_VALID}" | grep -Eq "flags:.* ad"; then
  LAT_1="$(echo "${OUT_VALID}" | awk '/Query time:/ {print $4 " ms"}')"
  pass "DNSSEC valid domain (ietf.org) returned NOERROR + AD flag (${LAT_1:-n/a})"
else
  fail "DNSSEC valid domain check failed against ${DNS_IP}"
fi

# 3. Broken DNSSEC rejection (must return SERVFAIL)
OUT_BAD="$(dig @"${DNS_IP}" +dnssec +time=4 +tries=1 dnssec-failed.org A 2>&1 || true)"
if echo "${OUT_BAD}" | grep -q "status: SERVFAIL"; then
  pass "Broken DNSSEC domain (dnssec-failed.org) correctly rejected with SERVFAIL"
else
  fail "dnssec-failed.org did NOT return SERVFAIL (DNSSEC validation may be disabled)"
fi

# 4. Warm cache latency check
OUT_WARM="$(dig @"${DNS_IP}" +time=4 +tries=1 ietf.org A 2>&1 || true)"
LAT_WARM="$(echo "${OUT_WARM}" | awk '/Query time:/ {print $4 " ms"}')"
if echo "${OUT_WARM}" | grep -q "status: NOERROR"; then
  pass "Warm cache query (ietf.org) succeeded (${LAT_WARM:-n/a})"
else
  fail "Warm cache query failed"
fi

echo "---------------------------------------------------------------"
if [[ "${FAILS}" -eq 0 ]]; then
  echo "ALL CHECKS PASSED."
  exit 0
else
  echo "${FAILS} CHECK(S) FAILED."
  exit 1
fi
