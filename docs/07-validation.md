# 07 — Validation

> **Outcome** Per-pass health workflow established
> **Time** ~5 min · ongoing
> **Prerequisites** Whole stack operational

```bash
sudo ./scripts/verify-dns-proxy.sh
```

## Manual checks

```bash
# Resolution chain
dig +short @192.0.2.251 grafana.inet.<your-domain>
# Expected: 192.0.2.252 (NPM-internal IP)

# End-to-end (LAN)
curl -sI https://grafana.inet.<your-domain> | head -3
# Expected: HTTP/2 200

# Public DDNS
dig +short home.<your-domain>
# Expected: matches your current WAN IP

# Cert chain
echo | openssl s_client -connect grafana.inet.<your-domain>:443 -servername grafana.inet.<your-domain> 2>/dev/null | grep "Verify return code"
# Expected: 0 (ok)
```

## Where to next

← [06](06-ddns.md) → (last) ↑ [Index](README.md)
