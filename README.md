# Internal DNS + reverse proxy — UniFi gateway + CoreDNS + NPM

> [!NOTE]
> **Status** Live · UCG-as-primary-DNS with forwarder rule into a dedicated CoreDNS LXC, plus an internal NPM and a DMZ NPM
> **Layer** Network
> **Public-ready** No · needs generalization pass before publishing
> **Target repo** `github.com/LieutenantJimmy/03-internal-dns-reverse-proxy`
> **Card text** *"DNS lives on the UniFi gateway. A small CoreDNS LXC handles internal-domain queries the gateway forwards to it. NPM does the actual reverse proxy. Centralised network management, distributed concerns."*

## Contents

- [At a glance](#at-a-glance)
- [The brief](#the-brief)
- [Architecture](#architecture)
- [Decisions journal](#decisions-journal)
- [Phases — how the resolver evolved](#phases--how-the-resolver-evolved)
- [What I learned](#what-i-learned)
- [What I'd do differently](#what-id-do-differently)
- [Limitations + disclaimers](#limitations--disclaimers)
- [References](#references)

---

## At a glance

Three pieces that together make every internal + public service nameable.

The **UniFi Cloud Gateway** is the only DNS server every LAN client knows about — DHCP hands out the gateway's IP as the sole resolver. The gateway then has **forwarder rules** for the internal-domain zones (`<INTERNAL_TLD>` and `<AD_DOMAIN>`) that send those specific queries to a small **CoreDNS** LXC. CoreDNS in turn either responds (wildcard for the internal-services TLD → returns the **internal NPM** IP) or forwards onward (AD-zone queries → the Domain Controller).

Reverse-proxy duty is split across two NPM instances. **NPM-internal** sits behind the wildcard, fronts every `*.<INTERNAL_TLD>` service with HTTPS via a public LE wildcard cert. **NPM-DMZ** lives on the public-facing VLAN, port-forwarded from WAN, with per-service certs for things like the public LLM chat and the VPN endpoint.

The whole point of the shape: **all network configuration is centralised on the gateway** so the UniFi UI's metrics + traffic rules + blocklists actually see every flow. Nothing is "fragmented" off in a side tool.

---

## The brief

What this stack has to deliver:

- **One name per service.** Every service should be reachable as `<name>.<INTERNAL_TLD>` from any device on the LAN — not `192.0.2.42:8080`.
- **Zero DNS edits when adding a service.** Provisioning friction kills internal services; the goal is "spin up the container, add an NPM proxy host, type the name, done".
- **HTTPS on internal services** with valid certs (no browser warnings). Means a public-trusted wildcard cert.
- **AD-aware.** AD DC needs to resolve its own SRV records; the resolver chain has to forward AD-domain queries to the DC.
- **Public + internal cleanly separated.** Public services on the DMZ proxy with their own certs; internal behind the LAN proxy. No service is "accidentally public" because of a DNS misconfiguration.
- **Centralised on the UniFi gateway** so the UI's metrics, traffic identification, and policy rules see every flow.

---

## Architecture

```mermaid
flowchart TB
    subgraph CLIENTS["LAN clients"]
        PC[Domain-joined PC]
        PHONE[Phone on WiFi]
    end

    subgraph GW["UniFi Cloud Gateway"]
        UCG[Sole DNS server<br/>handed out via DHCP]
        UCG_FWD[Forwarder rules<br/>internal-domain → CoreDNS<br/>everything else → upstream]
    end

    subgraph CDN_BOX["CoreDNS (small Alpine LXC)"]
        CDN[Authoritative for<br/>internal-services TLD<br/>+ wildcard template]
    end

    subgraph PROXY_LAYER["Reverse proxy"]
        NPM_INT[NPM-internal<br/>wildcard cert<br/>fronts every internal service]
        NPM_DMZ[NPM-DMZ<br/>VLAN-isolated<br/>WAN-port-forwarded]
    end

    subgraph BACKENDS["Backends"]
        INT_SVCS[(internal services<br/>Grafana / Authentik / Supabase / etc)]
        AD[Domain Controller<br/>AD-domain SRV records]
        PUB_SVCS[(public services<br/>chat / VPN endpoint)]
    end

    PC --> UCG
    PHONE --> UCG
    UCG --> UCG_FWD
    UCG_FWD -->|internal-services TLD| CDN
    UCG_FWD -->|AD domain| CDN
    UCG_FWD -->|everything else| UPSTREAM[1.1.1.1 / 8.8.8.8]

    CDN -->|wildcard returns NPM-internal IP| NPM_INT
    CDN -->|forward AD-domain queries| AD

    NPM_INT --> INT_SVCS
    NPM_DMZ --> PUB_SVCS
```

**CoreDNS zones** (only the two the gateway forwards in):

| Zone | Plugin | Behaviour |
|---|---|---|
| internal-services TLD (e.g., `<INTERNAL_TLD>`) | `template IN A` | **Wildcard** → returns NPM-internal IP for every `*.<INTERNAL_TLD>` query |
| AD domain (e.g., `<AD_DOMAIN>`) | `forward` | Sent to the Domain Controller for AD SRV + machine records |

> [!NOTE]
> CoreDNS doesn't see queries for the public domain or anything else. The gateway handles those itself via its own upstream resolvers. CoreDNS is **only** the destination for the two internal zones the gateway forwards in.

---

## Decisions journal

### Why UniFi Cloud Gateway as the sole client-facing DNS

The most important shape decision in this whole project. The alternative was: hand CoreDNS's IP to clients via DHCP, let CoreDNS handle every query directly, gateway sees nothing. That's how every "homelab DNS" tutorial assumes you'll do it.

Picked the opposite: **gateway is the only DNS clients ever talk to**, with a forwarder rule that routes the two internal zones to CoreDNS. Reasons:

- **Centralised network management.** The UniFi UI's DNS-aware metrics, the traffic-identification dashboards, the policy + firewall rules — all of those work because the gateway sees every DNS query. Putting CoreDNS in front of the gateway hides traffic from the UI that the UI was built to see.
- **Single source of truth for client configuration.** DHCP, DNS, VLAN routing, firewall rules — all on the gateway. No fragmented config across multiple boxes.
- **CoreDNS becomes a small specialist instead of a general-purpose resolver.** Easier to reason about, easier to upgrade, smaller blast radius if it dies (gateway can fall back to upstream public DNS for the brief window before someone notices).

> [!IMPORTANT]
> **Picked gateway-primary + forwarder-to-CoreDNS.** The fragmented "CoreDNS does everything" architecture is fashionable in homelab tutorials but loses too much value the UniFi UI provides for free. Centralising on the gateway is the right call when you've already invested in the UniFi ecosystem.

### Why CoreDNS specifically (for the role it does play)

For the small slice of queries CoreDNS handles, it's the right tool:

| Resolver | Strength | Why not for this role |
|---|---|---|
| **CoreDNS** | Programmable plugin model, native template plugin for wildcards, used by Kubernetes | None — fits the role |
| Unbound | Best-in-class recursive resolver | No template/wildcard plugin — every service needs an explicit record |
| BIND | Industry standard | Heavy, complex zone files for a tiny problem |

The `template` plugin is the killer feature — one config block makes every `*.<INTERNAL_TLD>` resolve to NPM without per-service DNS edits. Provisioning a new service is "spin up the container, add an NPM proxy host, type the name" — DNS becomes invisible infrastructure.

### Why one wildcard NPM target instead of per-service ports

Could have run every internal service on its own port and let users remember the port mapping. Or could front everything with NPM and use HTTPS with proper hostnames.

NPM front means: `https://<service>.<INTERNAL_TLD>` instead of `http://<host>:<port>`. Names instead of IP+port. HTTPS with a real public-trusted wildcard cert instead of "click through certificate warning". Single point to add/remove access. This is the "boring middleware" that makes the rest of the homelab feel like a real product.

### Why NPM-internal and NPM-DMZ as separate instances

Two NPMs because two trust zones:

| NPM-internal | NPM-DMZ |
|---|---|
| Reachable only from LAN | Reachable from internet |
| Wildcard cert for `*.<INTERNAL_TLD>` | Per-service public certs |
| No WAN port-forward | Gateway forwards 80/443 here |
| Hosts internal admin UIs | Hosts public-facing services |

Mixing them on one NPM would mean accidentally exposing an internal admin UI to the internet because of a config slip — not worth the risk for the small operational saving.

### Why Cloudflare DDNS for the public hostnames

Consumer fibre is dynamic-IP. Public hostnames (the VPN endpoint, the public app subdomain) need to follow the WAN IP when it changes. A small dedicated container runs the Cloudflare API client on a short interval (~5 min) and updates the relevant A records when the IP shifts. Cloudflare-side TTL set to 60 seconds so propagation is fast.

---

## Phases — how the resolver evolved

```mermaid
gantt
    title DNS + reverse proxy lifecycle
    dateFormat YYYY-MM-DD
    axisFormat %b %d

    section Cluster era
    CoreDNS + NPM-internal + DDNS as CTs       :2026-04-09, 5d

    section Migration
    All three CTs restored to new host          :crit, 2026-04-15, 1d
    Gateway forwarder rules reconfirmed         :crit, 2026-04-15, 1d

    section Post-migration
    NPM-DMZ stood up on isolated tenant VLAN    :2026-04-26, 1d
    Identity-stack subdomains pointed at NPM    :2026-04-19, 1d
```

### Phase 1 — Cluster era

Original CoreDNS, NPM-internal, and DDNS as three small CTs on the cluster. The wildcard cert provisioned via NPM's built-in LE integration (DNS-01 challenge against Cloudflare). Boring and stable — no incidents during the cluster's production run.

### Phase 2 — Migration to single-host

All three CTs restored from PBS to the new host. Same configs, same IPs, same certs. CoreDNS came up first in the restore order (because everything else needs DNS), then NPM-internal, then DDNS. Took maybe 20 minutes total. Gateway forwarder rules didn't need changing — CoreDNS was at the same internal IP after restore.

### Phase 3 — Post-migration evolution

**NPM-DMZ stood up on its own VLAN** when public-facing services needed exposure. Separate CT, separate cert store, separate firewall posture — see [project 12](../../12-vlan-tenant-isolation/) for the VLAN trust-zone pattern.

**Identity stack split** added a few new internal service names — wildcard handled them automatically, only NPM proxy hosts changed, not DNS. The wildcard pattern paying for itself.

---

## What I learned

**Centralising on the gateway means the UniFi UI keeps working.** Every "homelab DNS" tutorial puts a custom resolver in front of the gateway and loses the UI's traffic-identification + DNS-aware metrics in the process. Keeping the gateway as the only client-facing DNS — and using a forwarder rule to delegate just the internal zones to CoreDNS — gives me both the wildcard convenience AND the UI's centralised view.

**The wildcard pattern is the secret weapon.** Once `*.<INTERNAL_TLD>` resolves to NPM, adding a service is "create the container, add the proxy host, type the name". DNS becomes invisible infrastructure. This is the right pattern for any internal-services environment that grows over time.

**Split-horizon scales better than unified DNS.** AD owning its own zone, CoreDNS owning the services zone, gateway forwarding both — gives each tool the kind of DNS authority it expects, without either trying to be the other.

**DDNS is one of those "set up once, forget forever" services.** Cloudflare DDNS on a short interval has run for months without intervention. Boring is good.

**Two NPMs is cheaper than one with mistakes.** The cost of running an extra NPM container is small. The cost of accidentally exposing an internal admin UI because of a config slip on a unified NPM is large. Pay the small cost.

---

## What I'd do differently

**Add IPv6 from day one.** The whole stack is IPv4-only because IPv6 setup at the gateway level wasn't trivial at the time. Adding IPv6 records + AAAA forwarding + dual-stack NPM listeners would be the obvious upgrade.

**Pre-bake the LE wildcard renewal automation.** NPM's built-in LE renewal works but the renewed cert has to be re-exported to the VPN container manually (see [project 04](https://github.com/LieutenantJimmy/04-strongswan-vpn-ad)). A small webhook on NPM that pushes the renewed cert to dependents would close the g