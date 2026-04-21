# ADR-022: Cloudflare Tunnel Token Mode

## TLDR

Run cloudflared in token mode, with Cloudflare's remote API as the sole source of truth for routing configuration — local `config.yaml` is intentionally absent.

**Status**: Accepted

**Decision date**: 2026-03-27

---

## Context

Helix Stax uses cloudflared to expose internal K3s services through a Cloudflare Zero Trust tunnel without opening inbound firewall ports. The tunnel (helix-hub-tunnel, ID: 9ddb756e-6655-4155-9630-9777a54fb5e4) runs as two pods in the `cloudflared` namespace on K3s.

Cloudflared supports three operating modes, and the choice determines where routing configuration lives:
- **Token mode**: A tunnel token is passed at startup. Cloudflare's API holds the ingress rules. Local config is ignored.
- **Credentials file mode**: A locally stored credentials JSON file authenticates the tunnel. A local `config.yaml` defines ingress rules.
- **Named tunnel mode**: Similar to credentials file, but tunnel identity is resolved by name rather than file.

During the 2026-03-27 platform rebuild session, operators discovered that previous attempts to modify routing by editing the Helm values (which wrote a `config.yaml` into the pod) had no effect. The tunnel was already in token mode — cloudflared ignores local config entirely when a token is present. The correct update path is the Cloudflare API (via CF API token or dashboard).

This lesson confirmed that token mode is the right choice for this environment and that the routing source-of-truth must be documented explicitly to prevent future wasted debugging time.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Token mode (current) | Tunnel runs with a token env var. Cloudflare API manages all ingress rules. No local config. | Simplest deployment — no config files to manage or version; routing changes via CF API or dashboard; no config drift between pod replicas | Routing config is in Cloudflare, not in Git; changes require CF API token | Cloudflare API provides audit log of tunnel config changes; Zero Trust Access policies satisfy access control requirements |
| **Option B**: Credentials file mode | Tunnel authenticates via a credentials JSON file stored in a K8s secret. Local `config.yaml` defines ingress rules. | Routing config in Git (config.yaml in Helm values); fully self-contained | Two sources of truth — K8s secret + config.yaml must stay in sync; pod restarts pick up config changes slowly; requires secret rotation when credentials change | Same compliance posture; slightly stronger GitOps purity since config is in repo |
| **Option C**: Named tunnel mode | Authenticates by tunnel name, credentials in local file, ingress in local config | Same as credentials file mode | Same operational complexity as Option B with no additional benefit | Same as Option B |

---

## Decision

We will use token mode. The tunnel token is stored as a K8s secret (`cloudflared-token`) and injected as an environment variable into the cloudflared Deployment. All ingress rule changes — adding new services, updating hostnames, changing origins — must be made via the Cloudflare API or dashboard, not via Helm values.

**Current routing configuration (as of 2026-03-27):**
```
Remote config v4:
  platform.helixstax.net -> http://178.156.233.12:80 (GitLab)
  catch-all -> 404
```

**Correct update procedure:**
```
1. Retrieve CF API token:
   bash ~/.claude/scripts/fetch-secret.sh CLOUDFLARE_API_TOKEN

2. Update tunnel ingress via CF API:
   PUT https://api.cloudflare.com/client/v4/accounts/{account_id}/cfd_tunnel/{tunnel_id}/configurations

3. Verify routing is live:
   curl -sI https://{hostname} | head -5
```

**Wrong update procedure (will have no effect):**
```
# DO NOT edit Helm values config.yaml — token mode ignores local config
# DO NOT restart cloudflared pods expecting config to reload from values.yaml
```

---

## Rationale

Token mode eliminates an entire class of operational errors: config drift between pod replicas, stale configs from previous Helm releases, and confusion about which source of truth is active. When there is only one place to update routing — the Cloudflare API — there is no ambiguity. The tradeoff is that routing config lives outside Git, but Cloudflare's API audit log tracks all changes with actor identity and timestamp.

For a two-replica cloudflared deployment, token mode also means both pods always have identical routing without any ConfigMap synchronization.

---

## Consequences

### Positive

- Zero config drift — both cloudflared pods always have identical routing from the Cloudflare API
- No local config files to manage, version, or keep in sync with Helm values
- Routing changes take effect immediately without pod restarts
- Cloudflare dashboard provides a visual map of all ingress rules
- Cloudflare API audit log records every routing change

### Negative

- Routing configuration is not in Git — not visible in `helm/cloudflared/` Helm values
- Adding a new service requires a Cloudflare API call, not a PR to the infrastructure repo
- CF API token must be available whenever routing changes are needed (stored in Cloudflare Workers KV via secrets-vault.helixstax.workers.dev)
- New operators will not see the routing config when reviewing the K8s manifests

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Document the Cloudflare API call format for adding/updating tunnel ingress rules | Wakeem Williams | 2026-04-06 | TBD |
| Add routing state to `docs/infrastructure/cloudflare-tunnel-state.md` | Wakeem Williams | 2026-04-06 | TBD |
| Update Helm values to explicitly remove any `config.yaml` block that would create confusion | Wakeem Williams | 2026-04-06 | TBD |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| cloudflared Deployment | Runs in token mode — env var `TUNNEL_TOKEN` is the only required config |
| Helm chart (`helm/cloudflared/`) | Must not include `config.yaml` ingress rules; they are ignored and misleading |
| Cloudflare Zero Trust dashboard | Primary interface for viewing and updating tunnel ingress rules |
| Cloudflare API | Required for programmatic routing changes |
| K8s secret `cloudflared-token` | Contains the tunnel token — must not be deleted or rotated without updating Cloudflare first |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| SOC 2 | CC6.6 | Logical access controls | Cloudflare Zero Trust Access policies enforce authentication before tunnel traffic reaches internal services |
| SOC 2 | CC8.1 | Change management | Cloudflare API audit log records all tunnel routing changes with actor identity and timestamp |
| ISO 27001 | A.13.1.3 | Segregation in networks | Tunnel provides network-level isolation — internal services are not directly reachable from the internet |
| NIST CSF 2.0 | PR.AC-5 | Network integrity protection | Cloudflare WAF + Zero Trust policies sit in front of all tunnel traffic |
| CIS Controls v8 | 12.2 | Establish and maintain a secure network architecture | All inbound traffic routes through Cloudflare — no direct inbound firewall ports required |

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
