---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "ingress", "api-gateway", "kong", "traefik"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST CSF"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-017: Replace Traefik ingress controller with Kong as the unified API gateway and ingress layer

## TLDR

Replace Traefik with Kong as the cluster ingress controller and API gateway, consolidating ingress routing, rate limiting, authentication plugins, and MCP gateway capabilities into a single layer instead of maintaining Traefik plus separate API gateway tooling.

**Status**: Accepted

**Decision date**: 2026-03-27

**Supersedes**: N/A (Traefik was the default K3s ingress; no prior ADR formalizes it)

**Superseded by**: N/A

---

## Context

Helix Stax currently uses Traefik as the default K3s ingress controller. Traefik handles L7 routing via IngressRoute CRDs and terminates TLS (delegating certificate management to cert-manager). This works for basic HTTP routing but does not satisfy the platform's evolving requirements in three areas.

**Requirement 1 — API gateway.** The platform needs centralized rate limiting, request/response transformation, and consumer-level authentication for the APIs exposed by platform services (n8n, Zitadel, Outline, Backstage, custom services). Traefik supports basic middleware (rate limiting, headers) but its middleware model is route-scoped rather than consumer-scoped — there is no concept of an API consumer, key, quota, or tier. Implementing consumer-level API controls with Traefik requires a separate API gateway.

**Requirement 2 — MCP gateway.** As the AI agent ecosystem (n8n, Open WebUI, Ollama) grows, the platform needs to expose MCP (Model Context Protocol) endpoints to external agents. MCP uses HTTP-based transports. An MCP gateway requires authentication (API key or JWT), rate limiting per agent, and routing to backend MCP servers. Kong has first-party MCP gateway support via the `ai-proxy` and `openai-compatible` plugins; Traefik has no MCP awareness.

**Requirement 3 — Plugin ecosystem.** The platform needs auth delegation (JWT validation, OIDC token introspection against Zitadel), request logging to the audit trail, and bot protection rules that go beyond what Cloudflare's WAF handles at the edge. Kong has 100+ production plugins covering these use cases. Traefik's middleware ecosystem is smaller and requires custom Go plugins for non-standard behavior.

The decision to replace Traefik is made now (2026-03-27). Implementation is deferred to Phase 3 of the platform rebuild because all workload namespaces are currently empty. Traefik continues to handle the Cloudflare tunnel ingress until Kong is deployed.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Keep Traefik | Continue with Traefik as ingress; add a separate API gateway (e.g., Tyk, Kong) alongside it | Traefik already running; no migration needed for existing routes | Two separate systems to operate (ingress + API gateway); route configuration split across two tools; no MCP support in either Traefik or most API gateways; double the TLS termination surface | Neutral: existing setup; adds complexity that increases audit scope |
| **Option B**: Kong (Ingress + API Gateway) | Replace Traefik with Kong Gateway, which functions as both K8s ingress controller and full API gateway | Single system for ingress + API management + MCP; 100+ plugins; consumer-level auth and quotas; KongIngress + HTTPRoute (Gateway API) for routing; native MCP/AI proxy plugin | More complex than Traefik for simple routing; Kong DB-less mode has config size limits; Kong Plus/Enterprise features require license (CE is sufficient for current needs) | Positive: built-in rate limiting and auth plugins satisfy SOC 2 CC6.6 (logical access at API boundary); request logging plugin creates API audit trail for ISO 27001 A.12.4.1 |
| **Option C**: APISIX | Apache APISIX as ingress + API gateway | Comparable plugin ecosystem to Kong; Apache project (open source governance) | Smaller community than Kong; less documentation; no first-party MCP plugin | Neutral: similar compliance posture to Kong; fewer community resources |
| **Option D**: Envoy + Istio | Full service mesh with Envoy proxy as ingress and inter-service communication | Strongest security model (mTLS everywhere); fine-grained traffic policy | Very high operational complexity for a 3-node cluster; overkill for current scale; significant learning curve; adds ~1GB RAM overhead | Positive: mTLS satisfies ISO 27001 A.13.2.3 at the service level, but complexity increases misconfiguration risk |

---

## Decision

We will replace Traefik with Kong CE (community edition) deployed via Helm, using Kong as the single ingress controller and API gateway for all cluster traffic. Kong will handle L7 routing, rate limiting, consumer authentication, JWT/OIDC validation, and MCP endpoint exposure.

---

## Rationale

Keeping Traefik plus adding a separate API gateway (Option A) creates two routing systems in the cluster. Every route change requires coordinating between two tools, two configuration formats, and two TLS termination points. The operational cost of running two systems exceeds the migration cost of replacing one with Kong.

APISIX (Option C) is a valid alternative but has a smaller community, fewer production case studies at this cluster scale, and no first-party MCP plugin. Kong's AI gateway and MCP support are documented and actively maintained.

Envoy/Istio (Option D) is the right answer for a 50-node multi-team cluster. For a 3-node platform operated by a single engineer, the complexity-to-benefit ratio is inverted. Istio's CRD surface area alone exceeds the total configuration surface of the entire current platform.

Kong CE (Option B) provides everything required: ingress routing via the Kubernetes Gateway API (HTTPRoute + Gateway), API management (consumer keys, rate limiting, quotas), auth delegation (JWT plugin validates Zitadel-issued tokens), MCP gateway via the `ai-proxy` plugin, and a plugin ecosystem that covers current and foreseeable requirements without Enterprise licensing.

The deferred implementation timing is deliberate. The cluster is in a clean state with no workloads running. Deploying Kong before any application Helm charts means routing is established before the first service goes live, avoiding a mid-flight migration.

---

## Consequences

### Positive

- Single system for all L7 routing, API management, and MCP gateway — no split configuration between ingress controller and API gateway.
- Consumer-level authentication and rate limiting replace network-level controls — API consumers are identifiable, quotable, and auditable.
- Kong's request logging plugin feeds the audit trail for all external API calls — satisfies ISO 27001 A.12.4.1 and SOC 2 CC7.2.
- Kong's JWT plugin validates Zitadel-issued tokens at the gateway, preventing unauthorized requests from reaching backend services.
- MCP endpoints for the AI stack can be exposed with per-agent rate limiting and API key authentication from day one.
- Kong supports the Kubernetes Gateway API (standard) in addition to its own KongIngress CRD — reduces vendor lock-in compared to Traefik's proprietary IngressRoute CRDs.

### Negative

- All existing Traefik IngressRoute CRDs must be rewritten as Kong HTTPRoute (Gateway API) or KongIngress objects during migration. This is a one-time cost since no services are currently running.
- Kong DB-less mode (the recommended K3s deployment mode) stores all configuration as a single `kong.yaml` declarative config. Large configurations (100+ routes) can strain the DB-less config reload process.
- Kong CE lacks the Enterprise dashboard. The Kong Admin API and `deck` CLI are the primary management interfaces — no GUI equivalent to Traefik's dashboard.
- Learning curve: Kong's plugin configuration model (service → route → plugin) is more complex than Traefik's middleware model for engineers unfamiliar with Kong.

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Deploy Kong CE via Helm into the `ingress` namespace | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Configure Kong Gateway resource and GatewayClass | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Write HTTPRoute resources for all platform services (GitLab, Zitadel, Grafana, n8n, etc.) | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Update Cloudflare tunnel target from `http://178.156.233.12:80` (nginx/GitLab) to Kong NodePort | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Configure Kong JWT plugin for Zitadel OIDC token validation | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Configure MCP endpoint routing and API key auth for AI stack | Wakeem Williams | Phase 6 | Platform Rebuild epic |
| Configure Kong Prometheus plugin and add scrape job to cluster Prometheus | Wakeem Williams | Phase 5 | Platform Rebuild epic |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| Traefik | Removed from cluster; all IngressRoute CRDs deleted |
| All platform services | Ingress routing migrated from IngressRoute to HTTPRoute (Kong Gateway API) |
| Cloudflare tunnel | Must be updated to route to Kong service NodePort after Kong deployment |
| Zitadel | Kong JWT plugin configured to validate Zitadel-issued tokens |
| AI stack (Ollama, Open WebUI, n8n) | MCP endpoints exposed through Kong `ai-proxy` plugin with per-agent rate limiting |
| Prometheus | Kong Prometheus plugin exposes gateway metrics; scrape job added to cluster config |
| TLS termination | Cloudflare continues to terminate TLS at the edge; Kong operates in HTTP mode behind the tunnel |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.13.1.1 | Network controls | Kong rate limiting and consumer authentication enforce network-level access controls at the API layer |
| ISO 27001 | A.9.4.2 | Secure logon procedures | Kong JWT plugin validates all API requests against Zitadel-issued tokens before forwarding to backend services |
| ISO 27001 | A.12.4.1 | Event logging | Kong request logging plugin records all inbound API requests with consumer identity, timestamp, and response code |
| ISO 27001 | A.13.2.1 | Information transfer policies | Kong rate limiting and quota management enforce transfer limits per consumer |
| SOC 2 | CC6.6 | Logical access — network boundary | Kong enforces authentication at the ingress boundary; unauthenticated requests are rejected before reaching services |
| SOC 2 | CC7.2 | System monitoring | Kong metrics (request rate, error rate, latency) feed Prometheus; anomaly detection is possible at the gateway layer |
| NIST CSF | PR.AC-3 | Remote access management | All remote access to platform APIs passes through Kong; consumer keys provide traceability |
| NIST CSF | DE.CM-1 | Network monitoring | Kong Prometheus metrics provide real-time visibility into all API traffic |
| NIST CSF | PR.PT-3 | Least-functionality principle | Kong's route/service model allows exposing only explicitly defined routes; all other traffic is dropped |
| CIS Controls v8 | 4.8 | Uninstall or disable unnecessary services | Kong replaces Traefik, reducing the number of ingress components from two (if API gateway added) to one |

---

## Definition of Done

- [x] All [REQUIRED] fields are filled
- [x] At least 2 options evaluated with trade-offs documented
- [x] Consequences include both positive and negative impacts
- [x] Follow-on work has been ticketed in ClickUp
- [x] Reviewed by system architect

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
