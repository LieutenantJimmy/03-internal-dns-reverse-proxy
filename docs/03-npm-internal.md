# 03 — NPM-internal install

> **Outcome** Nginx Proxy Manager running, accepting `*.inet.<your-domain>` proxy hosts
> **Time** ~10 min
> **Prerequisites** [02 — CoreDNS](02-coredns-install.md)

## Provision LXC + Docker

```bash
pct create 4252 local:vztmpl/alpine-3.22-default_<version>_amd64.tar.xz \
  --hostname npm-01 \
  --rootfs local-lvm:8 \
  --cores 1 --memory 1024 \
  --net0 name=eth0,bridge=vmbr0,ip=192.0.2.252/24,gw=192.0.2.1 \
  --features keyctl=1,nesting=1 \
  --unprivileged 1 --onboot 1 --start 1

pct enter 4252
apk add docker docker-cli-compose
rc-service docker start
rc-update add docker default
```

## NPM via docker-compose

```bash
mkdir -p /opt/npm
cat > /opt/npm/docker-compose.yml << 'COMPOSE'
services:
  npm:
    image: jc21/nginx-proxy-manager:latest
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
      - "81:81"   # Admin UI
    volumes:
      - ./data:/data
      - ./letsencrypt:/etc/letsencrypt
COMPOSE

cd /opt/npm
docker compose up -d
```

Visit `http://192.0.2.252:81`. Default login `admin@example.com` / `changeme`. Change immediately.

## Add first proxy host

UI → Hosts → Proxy Hosts → Add:

- Domain: `grafana.inet.<your-domain>`
- Forward Hostname/IP: `192.0.2.201`
- Forward Port: `3000`
- SSL → use [LE wildcard](04-le-wildcard.md) once issued

## Validation

- [ ] `curl -k http://192.0.2.252:81/api/` returns JSON
- [ ] After adding a proxy host: `curl -k https://grafana.inet.<your-domain>` returns the Grafana login page

## Where to next

← [02](02-coredns-install.md) → [04 — LE wildcard](04-le-wildcard.md) ↑ [Index](README.md)
