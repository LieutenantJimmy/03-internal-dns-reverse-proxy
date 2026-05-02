# Scripts

| Script | Purpose | When to run |
|---|---|---|
| `verify-dns-proxy.sh` | Read-only end-to-end DNS + proxy chain check | After every change + weekly |

## Usage

```bash
DOMAIN=inet.your-domain TEST_HOST=grafana.inet.your-domain ./verify-dns-proxy.sh
```
