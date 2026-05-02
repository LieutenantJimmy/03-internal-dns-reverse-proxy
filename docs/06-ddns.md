# 06 — DDNS

> **Outcome** Public A records (`home.<your-domain>`, `chat.<your-domain>`, etc.) auto-update when WAN IP changes
> **Time** ~10 min
> **Prerequisites** [05 — NPM-DMZ](05-npm-dmz.md)

## Provision a tiny LXC

```bash
pct create 4253 ... --hostname ddns-01 \
  --memory 128 --rootfs local-lvm:2 \
  --net0 name=eth0,bridge=vmbr0,ip=192.0.2.253/24,gw=192.0.2.1 \
  ...
```

## ddclient

```bash
pct enter 4253
apk add ddclient

cat > /etc/ddclient/ddclient.conf << 'CONF'
use=web, web=https://api.ipify.org
ssl=yes
protocol=cloudflare
zone=<your-domain>
login=token
password=REPLACE_WITH_CLOUDFLARE_API_TOKEN
home.<your-domain>
chat.<your-domain>
CONF
chmod 600 /etc/ddclient/ddclient.conf

rc-service ddclient start
rc-update add ddclient default
```

## Cloudflare TTL

For zone records managed by ddclient, set TTL = 60s in Cloudflare DNS UI. Faster propagation when IP changes.

## Validation

- [ ] `dig +short home.<your-domain>` matches `curl -s https://api.ipify.org`
- [ ] After WAN IP change, propagation completes within ~5 min

## Where to next

← [05](05-npm-dmz.md) → [07 — Validation](07-validation.md) ↑ [Index](README.md)
