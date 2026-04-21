# ADR-023: Kong as API Gateway and MCP Gateway

## TLDR

Replace Traefik with Kong as the primary ingress controller, API gateway, and MCP server gateway — consolidating ingress, authentication, rate limiting, and MCP protocol handling into a single platform.

**Status**: Accepted

**Decision date**: 2026-03-27

**Note**: Not yet deployed. This ADR records the architectural decision made on 2026-03-27. Implementation is tracked in the Platform Rebuild Phase 4.

---

## Context

Helix Stax previously used Traefik as its ingress controller. The 2026-03-27 platform rebuild removed all namespace workloads, including Traefik. A replacement must be selected before services are redeployed.

Beyond basic ingress, Helix Stax has a specific requirement that drove this decision: exposing MCP (Model Context Protocol) servers — the Cloudflare MCP server and future custom MCP servers — to external agents and tools such as Claude Code, Cursor, and Amazon Q. MCP servers require:
- Protocol-level handling (SSE streams, WebSocket upgrades, long-lived connections)
- Authentication enforcement (API keys or OIDC tokens) before any request reaches the backend
- Rate limiting per client to prevent runaway agent loops
- Request/response logging for audit and debugging
- A single stable external endpoint that abstracts the internal server topology

Traefik handles basic ingress well but has no native understanding of MCP protocol semantics and limited plugin options for authentication and rate limiting without purchasing Traefik Enterprise.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Kong | API gateway with native plugin ecosystem — authentication, rate limiting, logging, request transformation. Kong has published MCP gateway support. | Native MCP support, rich plugin ecosystem (key-auth, OIDC, rate-limiting, request-logging), declarative config via KongIngress CRDs, CNCF project, strong RBAC | Heavier than Traefik; requires PostgreSQL or DB-less mode decision; more complex to configure initially | Satisfies API access control, logging, and rate-limit requirements for SOC 2 and NIST; Plugin-based architecture makes compliance controls auditable |
| **Option B**: Traefik (keep) | Continue with Traefik as ingress; add a separate API gateway for MCP | Familiar, already tested in this cluster | Traefik + separate MCP gateway = two ingress layers; more hops, more complexity; Traefik Enterprise required for advanced auth plugins | Harder to enforce consistent auth and logging across all entry points |
| **Option C**: Direct exposure | Expose MCP servers directly via K8s LoadBalancer or NodePort | Simplest | No auth, no rate limiting, no logging — direct exposure of MCP servers is unacceptable | Fails SOC 2 CC6.6, NIST PR.AC-3; no access control |
| **Option D**: Custom proxy | Write a small proxy in Go or Node that handles MCP routing | Full control, minimal footprint | Reinvents the wheel; maintenance burden; no community support; security risk from custom auth implementation | Auth implementation would need to be audited separately; not recommended |

---

## Decision

We will deploy Kong (Kong Ingress Controller + Kong Gateway) on K3s as the sole ingress controller, API gateway, and MCP gateway. Traefik will not be redeployed.

**Kong deployment topology:**
```
Internet
  |
Cloudflare (WAF + DDoS)
  |
cloudflared tunnel
  |
Kong Gateway (K3s)
  +-- Kong Ingress Controller (replaces Traefik)
  +-- KongPlugin: key-auth or OIDC (per service)
  +-- KongPlugin: rate-limiting (per consumer)
  +-- KongPlugin: request-logging (all routes)
  +-- MCP route: /mcp/* -> MCP server backends
  |
Internal K3s services (GitLab, Zitadel, Grafana, ArgoCD, etc.)
MCP servers (cloudflare-mcp, future custom MCP servers)
```

**DB-less vs PostgreSQL mode**: Kong will run in DB-less mode initially (declarative config via `kong.yaml` in a K8s ConfigMap). PostgreSQL-backed mode is evaluated when the team count exceeds 3 or when Kong Manager UI is required.

---

## Rationale

Kong's native MCP support eliminates a separate gateway for MCP traffic. The plugin ecosystem handles authentication, rate limiting, and logging without custom code. A single ingress layer is simpler to operate and reason about than Traefik for ingress plus a separate proxy for MCP. The compliance benefits are concrete: every request through Kong is logged, authenticated, and rate-limited by policy — not by application code.

---

## Consequences

### Positive

- Single ingress and gateway layer — no Traefik + separate proxy topology
- Native MCP protocol handling for SSE streams and long-lived connections
- Auth plugins (key-auth, OIDC) enforce access control before requests reach backends
- Rate limiting prevents runaway agent loops from consuming backend resources
- Request logging provides a complete audit trail of all external API access
- DB-less mode means no external PostgreSQL dependency for Kong itself at launch

### Negative

- Kong is heavier than Traefik — higher memory footprint on heart (which is already ~71% utilized running GitLab)
- KongIngress CRDs require learning a new resource model compared to Traefik IngressRoute
- DB-less mode requires restarting Kong pods to apply config changes (no hot reload via API)
- Kong Manager UI requires enterprise license or PostgreSQL-backed mode
- MCP plugin maturity: Kong's MCP support is newer than its core plugin ecosystem — may require monitoring for breaking changes

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Deploy Kong via Helm on K3s (DB-less mode) | Wakeem Williams | 2026-04-13 | Platform Rebuild Phase 4 |
| Configure KongIngress routes for all existing services (GitLab, Zitadel, Grafana, ArgoCD) | Wakeem Williams | 2026-04-20 | TBD |
| Configure MCP route with key-auth plugin for Cloudflare MCP server | Wakeem Williams | 2026-04-20 | TBD |
| Set rate-limiting plugin: 100 requests/minute per API key on MCP routes | Wakeem Williams | 2026-04-20 | TBD |
| Enable request-logging plugin and route logs to Loki | Wakeem Williams | 2026-04-27 | TBD |
| Document Kong declarative config schema and update procedure | Wakeem Williams | 2026-04-27 | TBD |
| Evaluate PostgreSQL-backed mode when team size grows | Wakeem Williams | TBD | TBD |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| Traefik | Removed — not redeployed after 2026-03-27 cluster wipe |
| Kong Gateway | New — primary ingress, API gateway, MCP gateway |
| Kong Ingress Controller | New — replaces Traefik IngressRoute CRDs with KongIngress CRDs |
| MCP servers (cloudflare-mcp, future) | Exposed via Kong MCP route with auth and rate-limiting |
| Cloudflare tunnel | Continues to terminate external TLS; forwards to Kong on port 80 |
| All internal K8s services | IngressRoute definitions migrate from Traefik CRDs to KongIngress CRDs |
| Loki | Receives Kong request logs for centralized log analysis |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| SOC 2 | CC6.6 | Logical and physical access controls | Kong key-auth and OIDC plugins enforce authentication on every external request |
| SOC 2 | CC6.7 | Restrict and log data transmission | Kong request-logging plugin captures all inbound requests with timestamps, consumer identity, and response codes |
| ISO 27001 | A.13.1.1 | Network controls | Kong acts as the single controlled entry point for all external traffic; no service is directly reachable |
| NIST CSF 2.0 | PR.AC-3 | Remote access management | MCP clients authenticate via API key before any request reaches backend MCP servers |
| NIST CSF 2.0 | DE.CM-1 | Network monitoring | Kong access logs fed to Loki + Grafana enable real-time anomaly detection on API traffic |
| CIS Controls v8 | 12.6 | Use of secure network management and communication protocols | Rate-limiting plugin prevents denial-of-service from misconfigured or malicious API clients |

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Cass Whitfield (System Architect) |
| **Date** | 2026-03-27 |
| **Last Reviewed** | 2026-03-27 |
| **Classification** | Internal |
| **Version** | 1.0 |
