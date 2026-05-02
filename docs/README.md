# Documentation index

| # | Doc | What it covers |
|---|---|---|
| 01 | [Prerequisites](01-prerequisites.md) | Domain plan, VLAN naming, public DNS for DDNS |
| 02 | [CoreDNS install + zones](02-coredns-install.md) | Alpine LXC, CoreDNS zones, split-horizon |
| 03 | [NPM-internal install](03-npm-internal.md) | Nginx Proxy Manager for `*.inet.<your-domain>` |
| 04 | [LE wildcard via DNS-01](04-le-wildcard.md) | Cloudflare DNS-01 challenge for `*.<your-domain>` |
| 05 | [NPM-DMZ for public services](05-npm-dmz.md) | Separate NPM in DMZ VLAN for public exposure |
| 06 | [DDNS](06-ddns.md) | Cloudflare DDNS keeping public A records current |
| 07 | [Validation](07-validation.md) | DNS resolution + reverse proxy round-trip |
