# 01 — Prerequisites

> **Outcome** Domain + zone names planned, VLAN allocation done, Cloudflare API token in hand
> **Time** ~15 min
> **Prerequisites** None

## Domain plan

| Zone | Owner | Purpose |
|---|---|---|
| `<your-domain>` | public DNS (Cloudflare) | Public services + DDNS-managed A records |
| `inet.<your-domain>` | CoreDNS (internal) | Wildcard → NPM-internal IP |
| `ad.<your-domain>` | AD DC | AD SRV + machine records |
| `4.168.192.in-addr.arpa` | CoreDNS | PTR reverse lookups |

## Cloudflare API token

For DNS-01 challenges (LE wildcard) + DDNS:

1. https://dash.cloudflare.com/profile/api-tokens → Create Token
2. Custom token with `Zone:DNS:Edit` on your specific zone (NOT all zones)
3. Save token offline — Cloudflare shows it once

## Validation

- [ ] Domain decided
- [ ] Cloudflare API token created with correct scope
- [ ] VLAN allocation: management VLAN + DMZ VLAN identified

## Where to next

← (first) → [02 — CoreDNS](02-coredns-install.md) ↑ [Index](README.md)
