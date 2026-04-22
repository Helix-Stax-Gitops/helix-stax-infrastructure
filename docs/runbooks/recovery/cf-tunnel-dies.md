# Recovery: Cloudflare Tunnel Dies

**Scenario**: The `helix-apps` Cloudflare Tunnel (primary ingress for `*.helixstax.net`) is down. All internal apps protected by the tunnel are unreachable from the public internet. Cloudflared pods are crashing, tunnel credentials expired/rotated, or the tunnel was deleted in CF.

**Severity**: P0 — Full external outage of internal apps.

**RTO target**: 15 minutes (restart) to 1 hour (rebuild)
**RPO target**: 0

---

## Symptoms

- `https://grafana.helixstax.net` / `argocd.helixstax.net` / etc. return CF error 1033 (tunnel offline) or 1034
- `kubectl -n cloudflared get pods` shows CrashLoopBackOff
- Cloudflared logs: `Register tunnel error: code: 1004, detail: tunnel credentials invalid`
- CF Dashboard → Zero Trust → Networks → Tunnels shows `helix-apps` as "Inactive"

---

## Prerequisites

- CF Admin Token with Tunnel scope
- kubectl admin on apps cluster
- CF Account ID
- Tunnel secret (TUNNEL_TOKEN in SealedSecret or CF Secrets Store)

---

## Diagnosis

1. Cloudflared pod status:
   ```bash
   kubectl -n cloudflared get pods
   kubectl -n cloudflared logs -l app=cloudflared --tail=50
   ```
2. Tunnel state via CF API:
   ```bash
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/cfd_tunnel" \
     | jq '.result[] | select(.name=="helix-apps") | {status, id, deleted_at}'
   ```
3. DNS records for tunnel CNAMEs:
   ```bash
   dig +short grafana.helixstax.net
   # Should return a <tunnel-id>.cfargotunnel.com CNAME
   ```

---

## Recovery procedure

### Path A — Restart cloudflared pods

1. Delete pods to force re-registration:
   ```bash
   kubectl -n cloudflared delete pods -l app=cloudflared
   ```
2. Watch them come back:
   ```bash
   kubectl -n cloudflared get pods -w
   ```
3. Check logs for successful registration:
   ```bash
   kubectl -n cloudflared logs -l app=cloudflared --tail=20 | grep -i "registered"
   ```

### Path B — Tunnel credentials expired/invalid

1. Generate a new tunnel token:
   ```bash
   curl -X POST -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/cfd_tunnel/$TUNNEL_ID/token" \
     | jq -r .result > /tmp/tunnel-token
   ```
2. Update the SealedSecret or Secret:
   ```bash
   kubectl -n cloudflared create secret generic cloudflared-token \
     --from-file=token=/tmp/tunnel-token \
     --dry-run=client -o yaml | kubeseal -o yaml > helm/cloudflared/sealed-secret.yaml
   # Commit and push; ArgoCD syncs.
   ```
3. Restart cloudflared pods (Path A step 1).

### Path C — Tunnel deleted in CF

1. Create a new tunnel:
   ```bash
   cloudflared tunnel create helix-apps
   # Or via CF API:
   curl -X POST -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     -H "Content-Type: application/json" \
     -d '{"name": "helix-apps", "config_src": "cloudflare"}' \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/cfd_tunnel" \
     | jq
   ```
2. Capture the new tunnel ID.
3. Re-create hostname routes (one per app):
   ```bash
   for host in grafana argocd devtron gitlab; do
     curl -X PUT -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
       -H "Content-Type: application/json" \
       -d "{\"config\": {\"ingress\": [ ... ]}}" \
       "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/cfd_tunnel/$NEW_TUNNEL_ID/configurations"
   done
   ```
   Reference `opentofu/cloudflare/tunnel-routes.tf` for the full ingress config.
4. Update DNS CNAMEs:
   ```bash
   # For each hostname, point at <NEW_TUNNEL_ID>.cfargotunnel.com
   ```
5. Update the cloudflared Secret with the new tunnel token (Path B).
6. Apply via OpenTofu if state is managed:
   ```bash
   cd opentofu/cloudflare/
   tofu apply -var="tunnel_id=<NEW_TUNNEL_ID>"
   ```

### Path D — Cluster-side DNS / networking issue

If cloudflared logs show connect errors to `*.cfargotunnel.com`:
1. Check cluster DNS from inside a pod:
   ```bash
   kubectl run -it --rm debug --image=alpine -- sh -c "nslookup api.cloudflare.com"
   ```
2. Check egress firewall — Hetzner Cloud Firewall must allow outbound 443:
   ```bash
   # Check tofu state
   cd opentofu/apps-cluster/
   tofu state show 'module.control_plane.hcloud_firewall.this'
   ```

---

## Verification

1. Cloudflared pods Ready:
   ```bash
   kubectl -n cloudflared get pods
   # All 1/1 Running
   ```
2. Tunnel status active:
   ```bash
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/cfd_tunnel/$TUNNEL_ID" \
     | jq .result.status
   # Expected: "healthy"
   ```
3. Each protected hostname responds:
   ```bash
   for host in grafana argocd; do
     echo -n "$host: "
     curl -s -o /dev/null -w "%{http_code}\n" https://$host.helixstax.net/
   done
   ```

---

## Post-recovery

- **audience::compliance** — Log the outage. Include duration — this is a customer-visible event if client apps are on the tunnel.
- If tunnel creds rotated: also rotate the SealedSecret's seal key if potentially exposed.
- Verify tunnel is redundant — run 2+ cloudflared replicas across nodes:
  ```bash
  kubectl -n cloudflared get deployment cloudflared -o jsonpath='{.spec.replicas}'
  ```
- Review: was the tunnel deleted by an operator or via a bug in OpenTofu? Add guard rails.
- Monitor: Grafana dashboard for tunnel health metrics (`cloudflared_tunnel_*`).

---

## Related runbooks

- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — If tunnel deletion was hostile
- [cf-dns-misconfiguration.md](cf-dns-misconfiguration.md) — If DNS is the root cause
- [git-cf-access-setup.md](../git-cf-access-setup.md) — CF Access (protection layer) setup
