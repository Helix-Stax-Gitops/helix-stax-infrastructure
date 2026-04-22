# Cloudflare Tunnel Routes — Apps Cluster Pre-wire

Pre-wires Cloudflare Tunnel ingress rules, DNS CNAMEs, and CF Access policies
for the Helix Stax apps cluster (Phase 3). Routes are registered before the
services exist — CF tunnel forwards **502 Bad Gateway** until the backend
(Kong edge proxy) comes up, which is expected and safe.

## What This Stack Manages

| Resource | Count | Purpose |
|----------|-------|---------|
| `cloudflare_tunnel_config` | 1 | Full tunnel ingress rule set (v16+) |
| `cloudflare_record` | 8 | Explicit CNAME records for apps cluster services |
| `cloudflare_access_application` | 6 | CF Access gates for admin-only UIs |
| `cloudflare_access_policy` | 6 | Allow Helix Admin emails on each gated app |

## Tunnel Ingress Rule Order

Cloudflare evaluates rules **top-to-bottom**, first match wins.

```
1. platform.helixstax.net       -> http://127.0.0.1:80          (GitLab, OVH origin loopback)
2. registry.platform.helixstax.net -> http://127.0.0.1:5050     (GitLab registry, loopback)
3. argocd.helixstax.net         -> Kong edge proxy               (admin-gated via CF Access)
4. grafana.helixstax.net        -> Kong edge proxy               (admin-gated via CF Access)
5. alertmanager.helixstax.net   -> Kong edge proxy               (admin-gated via CF Access)
6. prometheus.helixstax.net     -> Kong edge proxy               (admin-gated via CF Access)
7. loki.helixstax.net           -> Kong edge proxy               (admin-gated via CF Access)
8. kong-admin.helixstax.net     -> Kong edge proxy               (admin-gated via CF Access)
9. id.helixstax.net             -> Kong edge proxy               (Zitadel — own auth)
10. rocketchat.helixstax.net    -> Kong edge proxy               (Rocket.Chat — own auth)
11. postiz.helixstax.net        -> Kong edge proxy               (Postiz — own auth)
12. (catch-all)                 -> http_status:404
```

Note: `*.helixstax.net` wildcard CNAME already covers all subdomains via DNS.
Explicit per-subdomain records are created for clarity and Tofu management.

## Access Policy Details

Admin-gated services require one of:
- `admin@helixstax.com`
- `contact@wakeemwilliams.com`

Session duration: 24 hours. Email OTP available (Google IdP in Zitadel is
separate — these Access apps use Cloudflare's built-in email OTP until
Zitadel OIDC is wired into CF Access).

Services with their own authentication (`id`, `rocketchat`, `postiz`) do NOT
have CF Access policies — they handle auth internally.

## Usage

### Initial Setup (after imperative bootstrap on 2026-04-21)

Resources already exist in Cloudflare — import them before first `tofu apply`:

```bash
export CLOUDFLARE_ACCOUNT_ID="57046d4890f574ed90c545f51acb67d8"
export CLOUDFLARE_ZONE_ID_NET="<fetch from vault>"

# Import all resources (see outputs.tf for full import block)
tofu import cloudflare_tunnel_config.apps_cluster \
  "$CLOUDFLARE_ACCOUNT_ID/9ddb756e-6655-4155-9630-9777a54fb5e4"

tofu import 'cloudflare_record.apps_cluster["argocd"]' \
  "$CLOUDFLARE_ZONE_ID_NET/bfb426fc666eb7b723f5f1e487d9f3fa"
# ... (see outputs.tf import_commands for all records)
```

### Future Changes

```bash
# Plan changes
tofu plan -var-file=../../terraform.tfvars

# Apply
tofu apply -var-file=../../terraform.tfvars
```

### Adding a New Service

1. Add entry to `apps_cluster_services` map in `variables.tf`
2. Set `admin_gated = true` if the service needs CF Access
3. Run `tofu apply` — creates DNS record and (if admin_gated) CF Access app/policy

## Token Requirements

| Operation | Token |
|-----------|-------|
| Tunnel config (PUT) | `CLOUDFLARE_TOKEN_ADMIN` (Account:Cloudflare Tunnel:Edit) |
| DNS records (CRUD) | `CLOUDFLARE_TOKEN_EDGE` (Zone:DNS:Edit) |
| CF Access apps | `CLOUDFLARE_TOKEN_ADMIN` (Account:Access:Edit) |

The Tofu provider uses a single token — use `CLOUDFLARE_TOKEN_ADMIN` as it
has both tunnel and Access permissions. DNS is handled by admin token too
(it has Zone:DNS:Edit scope as well).

## Known Constraints

- `postiz.helixstax.net` and `chat.helixstax.net` already had explicit CNAME
  records before this stack. They are NOT imported here — manage separately
  or import manually.
- GitLab routes (`platform.helixstax.net`, `registry.platform.helixstax.net`)
  target the OVH origin loopback, not Kong. They are preserved in tunnel
  config via `preserve_gitlab_routes = true` but DNS/Access for them is
  managed outside this stack.
