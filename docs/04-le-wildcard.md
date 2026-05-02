# 04 — LE wildcard via DNS-01

> **Outcome** `*.<your-domain>` wildcard cert issued via Cloudflare DNS-01, NPM auto-renews
> **Time** ~10 min
> **Prerequisites** [03 — NPM-internal](03-npm-internal.md) · Cloudflare API token from [doc 01](01-prerequisites.md)

## Add cert via NPM UI

NPM → SSL Certificates → Add SSL Certificate → Let's Encrypt:

- Domain Names: `*.<your-domain>`, `<your-domain>`
- Email: your email
- Use a DNS Challenge: **Yes**
- DNS Provider: Cloudflare
- Credentials File Content: paste `dns_cloudflare_api_token = REPLACE_WITH_TOKEN`
- I Agree → Save

NPM uses the token to add the LE TXT record, validates, gets the cert. ~30 seconds.

## Use the cert in proxy hosts

For every existing + future proxy host: SSL tab → SSL Certificate → pick the wildcard. HSTS recommended. Force SSL recommended.

## Auto-renewal

NPM auto-renews 30 days before expiry. Verify in Settings → Renewal History.

## Validation

- [ ] Cert exists in NPM with status "Valid"
- [ ] `openssl s_client -connect grafana.inet.<your-domain>:443 -servername grafana.inet.<your-domain> </dev/null 2>&1 | grep "Verify return code"` shows `0 (ok)`
- [ ] No browser cert warning when visiting an internal service

## Where to next

← [03](03-npm-internal.md) → [05 — NPM-DMZ](05-npm-dmz.md) ↑ [Index](README.md)
