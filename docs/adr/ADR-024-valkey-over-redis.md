# ADR-024: Valkey over Redis

## TLDR

Use Valkey as the in-memory cache and data structure store across all Helix Stax services instead of Redis, due to Redis's license change to SSPL.

**Status**: Accepted

**Decision date**: 2026-03-25

**Note**: Retroactive ADR. Valkey was deployed on 2026-03-27 with ServiceMonitor, Grafana dashboard, and PrometheusRule alerts. This ADR records the rationale for the decision made during initial stack design.

---

## Context

Helix Stax requires an in-memory data structure store for session caching, pub/sub messaging, and queue operations. Redis is the industry standard for this workload, but in March 2024, Redis Ltd. relicensed Redis 7.4+ under the Server Side Public License (SSPL) and the Redis Source Available License (RSALv2). SSPL requires that any company offering Redis as a service must release their full service stack as open source — a condition incompatible with a commercial consulting platform.

Helix Stax's compliance posture requires open-source components with permissive licenses (BSD, MIT, Apache 2.0). SSPL is not an OSI-approved open-source license. Using Redis 7.4+ would create legal exposure if Helix Stax ever offers hosted Redis to clients as part of a managed services tier.

The open-source community forked Redis 7.2.4 (the last BSD-licensed version) and formed Valkey under the Linux Foundation in April 2024.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Valkey | Linux Foundation fork of Redis 7.2.4, BSD license, drop-in compatible | BSD license (OSI approved), drop-in replacement for Redis clients, Linux Foundation governance, active development from AWS, Google, Oracle contributors, compatible with existing Redis Helm charts | Newer project (April 2024), smaller community than Redis at launch | No SSPL exposure; clean open-source licensing satisfies procurement and client due diligence |
| **Option B**: Redis (SSPL) | Continue using Redis 7.4+ under SSPL | Largest community, most mature tooling, familiar operator experience | SSPL is not OSI-approved; legal risk if offering managed Redis to clients; incompatible with Helix Stax's OSS-first policy | Creates licensing risk that could block enterprise client contracts |
| **Option C**: KeyDB | Multi-threaded Redis fork, BUSL license | Higher throughput than Redis on multi-core | BUSL has similar commercial restrictions to SSPL; not BSD | Same licensing concern as Redis SSPL |
| **Option D**: Dragonfly | Modern Redis-compatible store, BSL license | Very high throughput, low memory footprint | BSL restricts production use in managed service offerings; immature ecosystem | BSL creates same managed-service restriction as SSPL |

---

## Decision

We will use Valkey in place of Redis across all Helix Stax services. All Redis references in Helm values, configuration, and documentation must use Valkey.

**Deployed state (as of 2026-03-27):**
- Helm chart: `bitnami/valkey`
- Namespace: `database`
- Memory limit: 384MB (`maxmemory 384mb`)
- Persistence: enabled (AOF)
- ServiceMonitor: enabled (Prometheus scrape)
- Grafana dashboard: provisioned
- PrometheusRule alerts: configured (memory > 90%, replication lag)

**Client compatibility:** Valkey is wire-protocol compatible with Redis. All Redis clients (ioredis, jedis, redis-py, go-redis) connect to Valkey without modification. No application code changes are required.

---

## Rationale

Valkey satisfies every technical requirement Redis does, with a BSD license that creates no legal risk for commercial operations. The Linux Foundation governance model provides a stable home for the project — AWS, Google, Oracle, and Ericsson are all active contributors. Drop-in compatibility means zero migration cost from existing Redis configurations. Dragonfly and KeyDB are technically interesting but both carry restrictive licenses that recreate the same problem Redis SSPL does for a managed services business.

---

## Consequences

### Positive

- BSD license with no commercial use restrictions
- Wire-protocol compatible — existing Redis clients work without changes
- Linux Foundation governance — not controlled by a single commercial vendor
- Active development from major cloud providers
- Drop-in replacement for Redis Helm charts (bitnami/valkey is a direct conversion of bitnami/redis)
- ServiceMonitor and Grafana dashboard provide full observability from day one

### Negative

- Smaller community than Redis — fewer StackOverflow answers and blog posts
- Valkey modules ecosystem is developing; some Redis modules are not yet ported
- Long-term divergence from Redis is possible as Valkey evolves independently
- GitLab CE bundles its own Redis instance — the Helix Stax Valkey instance is not used by GitLab (GitLab manages its own Redis)

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Verify all service Helm values reference Valkey host, not Redis | Wakeem Williams | 2026-04-13 | TBD |
| Confirm Zitadel cache config points to Valkey when deployed | Wakeem Williams | 2026-04-13 | TBD |
| Set Valkey maxmemory-policy to `allkeys-lru` for cache use cases | Wakeem Williams | 2026-04-06 | TBD |
| Review Valkey release notes quarterly for security patches | Wakeem Williams | Ongoing | TBD |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| Valkey | New deployment in `database` namespace — primary cache layer |
| Zitadel | Will use Valkey for session caching on deployment |
| n8n | Will use Valkey for queue and Bull job management |
| Any future service requiring caching or pub/sub | Must use Valkey, not Redis |
| GitLab CE | Not affected — GitLab bundles its own Redis instance managed separately |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.18.1.2 | Intellectual property rights | BSD license ensures all software IP is used within legal bounds; no SSPL exposure |
| SOC 2 | CC8.1 | Change management | Decision recorded with alternatives evaluated and rationale documented |
| NIST CSF 2.0 | GV.OC-01 | Organizational context and legal requirements | Licensing decision protects against regulatory and commercial risk |
| CIS Controls v8 | 2.1 | Establish and maintain a software inventory | Valkey replaces Redis in the authorized software inventory; no unlicensed Redis in production |

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Cass Whitfield (System Architect) |
| **Date** | 2026-03-25 |
| **Last Reviewed** | 2026-03-27 |
| **Classification** | Internal |
| **Version** | 1.0 |
