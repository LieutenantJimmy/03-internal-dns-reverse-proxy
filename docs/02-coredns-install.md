# 02 — CoreDNS install + zones

> **Outcome** Alpine LXC running CoreDNS with split-horizon zones, queryable from the LAN
> **Time** ~15 min
> **Prerequisites** [01](01-prerequisites.md)

## Provision LXC

```bash
pct create 4251 local:vztmpl/alpine-3.22-default_<version>_amd64.tar.xz \
  --hostname coredns-01 \
  --rootfs local-lvm:4 \
  --cores 1 --memory 512 \
  --net0 name=eth0,bridge=vmbr0,ip=192.0.2.251/24,gw=192.0.2.1 \
  --unprivileged 1 --onboot 1 --start 1
```

## Install CoreDNS

```bash
pct enter 4251
apk update && apk add coredns
```

## Zones

See [`../configs/coredns/Corefile`](../configs/coredns/Corefile) for the full file. Key blocks:

```
inet.<your-domain> {
    template IN A {
        answer "{{ .Name }} 60 IN A 192.0.2.252"   # Wildcard → NPM-internal IP
    }
}

ad.<your-domain> {
    forward . 192.0.2.254          # AD DC IP
}

. {
    forward . 1.1.1.1 8.8.8.8 {
        prefer_udp
    }
}
```

```bash
mkdir -p /etc/coredns/zones
cp Corefile /etc/coredns/Corefile
rc-service coredns start
rc-update add coredns default
```

## Validation

- [ ] `dig @192.0.2.251 grafana.inet.<your-domain> +short` returns NPM-internal IP
- [ ] `dig @192.0.2.251 _ldap._tcp.ad.<your-domain> SRV` returns AD SRV records
- [ ] `dig @192.0.2.251 google.com` returns a public IP (forwarder works)

## Where to next

← [01](01-prerequisites.md) → [03 — NPM-internal](03-npm-internal.md) ↑ [Index](README.md)
