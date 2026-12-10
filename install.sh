#!/usr/bin/env bash
set -euo pipefail

# Hardened Unbound + WireGuard DNS installer for Debian 12/13 and Ubuntu 24.04.
# Refuses to bind port 53 publicly; requires wg0 with WG_IP (default 10.66.0.1).

WG_IFACE="${WG_IFACE:-wg0}"
WG_IP="${WG_IP:-10.66.0.1}"
WG_SUBNET="${WG_SUBNET:-10.66.0.0/24}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: Run as root (sudo ./install.sh)." >&2
  exit 1
fi

if ! ip -4 addr show dev "${WG_IFACE}" 2>/dev/null | grep -q "${WG_IP}"; then
  echo "ERROR: Interface ${WG_IFACE} with IP ${WG_IP} was not found." >&2
  echo "Configure WireGuard first (see wg0.conf.example) so Unbound never falls back to 0.0.0.0." >&2
  exit 1
fi

echo "[1/5] Installing Unbound, root trust anchor data, and dig tools..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq unbound dns-root-data dnsutils

echo "[2/5] Preparing DNSSEC root trust anchor..."
mkdir -p /var/lib/unbound
chown -R unbound:unbound /var/lib/unbound
unbound-anchor -a /var/lib/unbound/root.key || true
chown unbound:unbound /var/lib/unbound/root.key

echo "[3/5] Installing hardened WireGuard-only Unbound configuration..."
mkdir -p /etc/unbound/unbound.conf.d
sed \
  -e "s|10.66.0.1|${WG_IP}|g" \
  -e "s|10.66.0.0/24|${WG_SUBNET}|g" \
  "${SCRIPT_DIR}/unbound.conf" > /etc/unbound/unbound.conf.d/private-wg.conf

# Remove Debian/Ubuntu remote-control defaults if absent or validate syntax
unbound-checkconf

echo "[4/5] Applying firewall rules (if UFW is active)..."
if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
  ufw allow in on "${WG_IFACE}" to "${WG_IP}" port 53 proto udp comment "Private Unbound DNS (UDP)"
  ufw allow in on "${WG_IFACE}" to "${WG_IP}" port 53 proto tcp comment "Private Unbound DNS (TCP)"
  ufw deny 53/udp comment "Block external DNS UDP"
  ufw deny 53/tcp comment "Block external DNS TCP"
fi

echo "[5/5] Enabling and starting Unbound..."
systemctl enable --now unbound
systemctl restart unbound

echo "DONE: Unbound is running on ${WG_IP}:53 (${WG_IFACE}) and 127.0.0.1:53."
echo "Run ./verify-dns.sh to verify zero public exposure and DNSSEC enforcement."
