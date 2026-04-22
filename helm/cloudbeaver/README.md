# CloudBeaver — Helix Stax

Self-hosted web-based database GUI. Provides visual access to PostgreSQL databases
running in the cluster without SSH or psql.

- **URL**: https://cloudbeaver.helixstax.net
- **Namespace**: tools
- **Chart**: avisto/cloudbeaver 1.1.4 (CloudBeaver CE 26.0.1)
- **Node**: helix-stax-cp (workload=platform)
- **Pre-configured connection**: Solar Leads (CNPG prod)

## Deploy

### Step 1 — Store admin password in vault

Generate a password and store it:

```bash
# Generate a random 24-char password
openssl rand -base64 18 | tr -d '=+/' | cut -c1-24
```

Store the output at `CLOUDBEAVER_ADMIN_PASSWORD` in secrets-vault.helixstax.workers.dev.

### Step 2 — Create K8s secret

Run on the CP node (or from workstation with KUBECONFIG set):

```bash
bash scripts/setup-cloudbeaver-secrets.sh
```

### Step 3 — Add Helm dependency

```bash
cd helm/cloudbeaver
helm dependency update
```

### Step 4 — Deploy

```bash
helm upgrade --install cloudbeaver helm/cloudbeaver \
  -n tools --create-namespace
```

### Step 5 — Add Cloudflare tunnel route

```bash
bash scripts/update-cf-tunnel-cloudbeaver.sh
```

### Step 6 — Verify

```bash
kubectl rollout status deployment/cloudbeaver -n tools
curl -I https://cloudbeaver.helixstax.net
# Expect: HTTP/2 200 or 302
```

## First Login

1. Navigate to https://cloudbeaver.helixstax.net
2. CloudBeaver will show an "Easy configuration" wizard on first launch.
   - Admin username: `cbadmin`
   - Admin password: (value from `CLOUDBEAVER_ADMIN_PASSWORD` in secrets-vault)
3. Complete the setup wizard. You can skip most options — the CNPG connection is already seeded.

## Browsing Solar Leads

After logging in:

1. In the left panel, expand **Connections**
2. You should see **Solar Leads (CNPG prod)** — click to connect
3. Enter the CNPG app credentials when prompted:
   - User: `app`
   - Auth: fetch from `helix-pg-app` secret in the `database` namespace:
     ```bash
     kubectl get secret helix-pg-app -n database -o yaml
     # Decode the value under .data.password with: echo <value> | base64 -d
     ```
4. Expand `solar_leads` database > `solar` schema > `leads` table
5. Right-click `leads` > **View Data** to browse records

## Rotating the Admin Password

1. Update the password in secrets-vault under key `CLOUDBEAVER_ADMIN_PASSWORD`
2. Re-run the secrets script:
   ```bash
   bash scripts/setup-cloudbeaver-secrets.sh
   ```
3. Restart the CloudBeaver pod to pick up the new secret:
   ```bash
   kubectl rollout restart deployment/cloudbeaver -n tools
   ```
4. Also update the password inside CloudBeaver UI (Administration > Users > cbadmin)
   since CloudBeaver stores its own user database in the PVC.

## SSO Pathway (Future)

CloudBeaver Community Edition does NOT support OIDC natively. To add Zitadel SSO:

1. Deploy `oauth2-proxy` as a sidecar or separate Deployment in the `tools` namespace
2. Configure Traefik ForwardAuth middleware pointing to oauth2-proxy
3. Register a new OIDC client in Zitadel for `cloudbeaver.helixstax.net`
4. Update the IngressRoute to add the ForwardAuth middleware

This is a Phase 2 security hardening item. For now, local admin auth is used.
The `tools` namespace is not exposed to untrusted users.

## Troubleshooting

**Pod stuck in Init/Pending**:
```bash
kubectl describe pod -l app.kubernetes.io/name=cloudbeaver -n tools
```

**Cannot connect to Solar Leads database**:
```bash
# Verify CNPG service is reachable from tools namespace
kubectl run -it --rm debug --image=postgres:16 --restart=Never -n tools -- \
  psql -h helix-pg-rw.database.svc.cluster.local -U app -d solar_leads
```

**Seeded connection not visible**:
- The mount path `/opt/cloudbeaver/workspace/.data/.product.runtime.config` is read on startup.
- If the workspace PVC was already initialized, CloudBeaver may not re-read the seed.
- Fix: delete the PVC and redeploy (data loss — connections must be re-entered).
  ```bash
  kubectl delete pvc -l app.kubernetes.io/name=cloudbeaver -n tools
  kubectl rollout restart deployment/cloudbeaver -n tools
  ```

**504 Gateway Timeout from Cloudflare**:
- CloudBeaver takes ~45s to start. Wait for readiness probe to pass:
  ```bash
  kubectl rollout status deployment/cloudbeaver -n tools --timeout=120s
  ```
