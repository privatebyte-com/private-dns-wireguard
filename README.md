<p align="center">
  <img src="./assets/banner.svg" alt="PrivateByte private-dns-wireguard banner" width="100%" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/license-MIT-111317?style=flat-square&labelColor=090a0b" alt="MIT License" />
  <img src="https://img.shields.io/badge/resolver-Unbound%20DNSSEC-111317?style=flat-square&labelColor=090a0b" alt="Unbound DNSSEC" />
  <img src="https://img.shields.io/badge/exposure-wg0%20only%20(no%20open%2053)-111317?style=flat-square&labelColor=090a0b" alt="wg0 only" />
  <a href="https://privatebyte.com/blog/cloudflare-1111-belgium-shutdown-self-hosted-unbound-dns-vps"><img src="https://img.shields.io/badge/PrivateByte-Full%20Guide-fafafa?style=flat-square&labelColor=090a0b" alt="Full Guide" /></a>
</p>

# Private Recursive DNS over WireGuard (`private-dns-wireguard`)

A minimal, security-hardened **Unbound + WireGuard** recursive DNS resolver template designed for a lightweight Linux KVM VPS (512 MB RAM and up).

Built for operators replacing third-party public resolvers (including users preparing for Cloudflare's **1.1.1.1** withdrawal from Belgium on **2 January 2027**) without ever exposing an open port-53 amplifier to the public internet.

## Security Defaults Included

| Control | Configuration | Purpose |
|---|---|---|
| **Zero public exposure** | `interface: 10.66.0.1` + `access-control: 0.0.0.0/0 refuse` | Strictly bound to `wg0` and loopback; installer aborts if `wg0` is missing |
| **Full DNSSEC validation** | `auto-trust-anchor-file` + `harden-dnssec-stripped: yes` | Validates root-to-leaf signatures directly against authoritative servers |
| **Query minimization** | `qname-minimisation: yes`, `hide-identity: yes`, `log-queries: no` | Sends minimum labels to root/TLD servers and disables query logging |
| **Split-tunnel DNS option** | `AllowedIPs = 10.66.0.1/32` (`wg0.conf.example`) | Encrypts and tunnels DNS queries only; regular web traffic stays direct |
| **Automated verification** | `./verify-dns.sh` | Verifies zero wildcard port 53 listeners, `AD` flag on valid domains, and `SERVFAIL` on broken DNSSEC |

## Quick Start (Debian 12/13 or Ubuntu 24.04)

```bash
git clone https://github.com/privatebyte-com/private-dns-wireguard.git
cd private-dns-wireguard
chmod +x install.sh verify-dns.sh

# 1. Configure /etc/wireguard/wg0.conf (see wg0.conf.example) and bring up wg0
# 2. Deploy Unbound strictly bound to 10.66.0.1 (wg0)
sudo ./install.sh

# 3. Verify zero public port-53 exposure and live DNSSEC enforcement
./verify-dns.sh 10.66.0.1
```

## Full Guides & Related Resources

* [Cloudflare 1.1.1.1 Leaving Belgium: DNS Alternatives & Self-Hosted Unbound over WireGuard](https://privatebyte.com/blog/cloudflare-1111-belgium-shutdown-self-hosted-unbound-dns-vps)
* [Self-Host AdGuard Home on a VPS (Docker + WireGuard DNS)](https://privatebyte.com/blog/how-to-self-host-adguard-home-vps)
* [How to Set Up a WireGuard VPN Server on a VPS](https://privatebyte.com/blog/how-to-set-up-wireguard-vpn-server-vps)
* [PrivateByte WireGuard Static IP Gateway (from $3/mo unmetered)](https://privatebyte.com/gateway)

Maintained by [PrivateByte](https://privatebyte.com/servers) (Amsterdam, London, and Dallas unmetered KVM SSD VPS from `$1.99/mo` Nano 512 MB RAM).

## License

MIT
