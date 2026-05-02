# 05 — NPM-DMZ for public services

> **Outcome** Second NPM in the DMZ VLAN, port-forwarded from WAN, hosts public services with their own LE certs
> **Time** ~15 min
> **Prerequisites** [04 — LE wildcard](04-le-wildcard.md) · DMZ VLAN exists ([project 12](../../12-vlan-tenant-isolation/))

## Provision

Same as [doc 03](03-npm-internal.md) but on the DMZ VLAN.

```bash
pct create 6002 local:vztmpl/alpine-... \
  --hostname npm-02 \
  --net0 name=eth0,bridge=vmbr0,tag=6,ip=198.51.100.2/28,gw=198.51.100.1 \
  ...
```

## Why a second NPM

Trust separation. NPM-internal (CT 4252) is reachable only from the LAN; NPM-DMZ (npm-02 on VLAN 6) is reachable from the internet via port-forward. Mixing them risks accidentally exposing an internal admin UI.

## Port-forward 80 + 443

UCG → Settings → Port Forwarding:
- TCP 80 → 198.51.100.2:80
- TCP 443 → 198.51.100.2:443

## Add public services

Per-service LE certs (NOT a wildcard — that lives on NPM-internal). Examples:

- `chat.<your-domain>` → Open WebUI VM at 192.0.2.130:8080
- `home.<your-domain>` → Currently the VPN endpoint (handled by strongSwan, not NPM)

## Validation

- [ ] `dig +short chat.<your-domain>` returns your WAN IP (via Cloudflare)
- [ ] `curl -I https://chat.<your-domain>` returns 200 (or auth redirect — both prove the proxy works)

## Where to next

← [04](04-le-wildcard.md) → [06 — DDNS](06-ddns.md) ↑ [Index](README.md)
