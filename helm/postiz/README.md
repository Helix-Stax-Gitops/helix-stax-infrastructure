# Postiz — Helm Chart

**App version**: v2.21.4
**Chart version**: 0.1.0
**Namespace**: automation
**URL**: https://postiz.helixstax.net
**Source**: https://github.com/gitroomhq/postiz-app

Postiz is an open-source social media scheduling tool. This is a custom Helm
chart — no official chart exists.

---

## Architecture

Postiz runs as a single container (Next.js frontend + NestJS backend in one
image). External dependencies:

| Dependency | Where | Connection |
|------------|-------|------------|
| PostgreSQL | CNPG `helix-pg` cluster, `database` ns | `DATABASE_URL` env var |
| Valkey | `valkey-primary.database.svc.cluster.local:6379` | `REDIS_URL` env var |
| Uploads (local mode) | PVC `postiz-uploads` on forge node | `/uploads` mount |

---

## Prerequisites

### 1. Create the PostgreSQL database

Postiz uses a new `postiz` database on the existing `helix-pg` CNPG cluster.
Do **not** create a new cluster.

```bash
# Apply the CNPG Database object (creates the DB and a postiz_user)
kubectl apply -f helm/postiz/templates/cnpg-database.yaml
```

Wait ~30 seconds for CNPG to provision the user. Then check the generated secret:

```bash
kubectl get secret postiz-pg-app -n database -o yaml
```

The secret has a `uri` key with the full PostgreSQL connection string.

### 2. Copy secrets into the automation namespace

CNPG generates secrets in the `database` namespace. Cross-namespace secret
references require a copy:

```bash
# Create automation namespace if it doesn't exist
kubectl create namespace automation --dry-run=client -o yaml | kubectl apply -f -

# Copy the PostgreSQL connection string
kubectl get secret postiz-pg-app -n database -o json \
  | jq 'del(.metadata.namespace, .metadata.resourceVersion, .metadata.uid, .metadata.creationTimestamp, .metadata.ownerReferences)
        | .metadata.name = "postiz-db-credentials"
        | .metadata.namespace = "automation"' \
  | kubectl apply -f -

# Copy the Valkey password
kubectl get secret valkey-auth -n database -o json \
  | jq 'del(.metadata.namespace, .metadata.resourceVersion, .metadata.uid, .metadata.creationTimestamp, .metadata.ownerReferences)
        | .metadata.name = "valkey-auth-copy"
        | .metadata.namespace = "automation"' \
  | kubectl apply -f -
```

### 3. Create the JWT secret

```bash
# Generate a 32-char random JWT secret
JWT_SECRET=$(openssl rand -base64 32)

kubectl create secret generic postiz-secrets -n automation \
  --from-literal=jwt-secret="${JWT_SECRET}"
```

### 4. (Optional) Zitadel SSO

If enabling SSO via Zitadel, create an OIDC application in Zitadel first:
- Application type: Web
- Auth method: POST (client secret)
- Redirect URI: `https://postiz.helixstax.net/api/auth/callback`

Then create the secret:

```bash
kubectl create secret generic postiz-oauth-secrets -n automation \
  --from-literal=client-id='<Zitadel client ID>' \
  --from-literal=client-secret='<Zitadel client secret>'
```

Set `oauth.enabled: true` in values.yaml before deploying.

### 5. (Optional) MinIO storage

For production, use MinIO instead of local filesystem storage. Create a
dedicated MinIO bucket `postiz-uploads` and an access key in the MinIO
console at https://minio.helixstax.net.

```bash
kubectl create secret generic postiz-storage-secrets -n automation \
  --from-literal=access-key='<MinIO access key ID>' \
  --from-literal=secret-key='<MinIO secret access key>'
```

Set `storageProvider: minio` in values.yaml.

---

## Deployment via Devtron

1. Add this chart to Devtron:
   - Devtron > Chart Store > Add Custom Chart
   - Path: `helm/postiz` from the `helix-stax-infrastructure` GitLab repo
   - Chart name: `postiz`

2. Create application:
   - Environment: `automation`
   - Namespace: `automation`
   - Values: use `helm/postiz/values.yaml`

3. Deploy.

---

## Deployment via Helm CLI (manual)

```bash
# From helix-stax-infrastructure repo root on the CP node
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

helm install postiz ./helm/postiz \
  --namespace automation \
  --create-namespace \
  -f helm/postiz/values.yaml

# Check status
kubectl rollout status deployment/postiz -n automation
kubectl get pods -n automation -l app.kubernetes.io/name=postiz
```

---

## Smoke Test After Deploy

```bash
# Pod is running
kubectl get pods -n automation -l app.kubernetes.io/name=postiz

# Health endpoint responds
kubectl exec -n automation deploy/postiz -- curl -s http://localhost:5000/api/health

# IngressRoute is registered in Traefik
kubectl get ingressroute -n automation

# Logs (watch for DB connection errors)
kubectl logs -n automation deploy/postiz --tail=50
```

---

## Cloudflare Tunnel

Add a tunnel route for `postiz.helixstax.net`:

```bash
# Update the cloudflared ConfigMap (cloudflared namespace)
# Add under ingress rules (before the catch-all):
#   - hostname: postiz.helixstax.net
#     service: http://traefik.kube-system.svc.cluster.local:80

kubectl patch configmap cloudflared-config -n cloudflared \
  --patch "$(cat <<'EOF'
# Add postiz.helixstax.net route
# Use the update-cf-tunnel script or patch manually
EOF
)"

# Restart cloudflared to pick up config
kubectl rollout restart deployment/cloudflared -n cloudflared
```

Also add a CNAME in Cloudflare DNS:
- Name: `postiz`
- Target: `<tunnel-id>.cfargotunnel.com`
- Proxied: yes

---

## Upgrading

```bash
# Pull latest chart + update image tag in values.yaml, then:
helm upgrade postiz ./helm/postiz \
  --namespace automation \
  -f helm/postiz/values.yaml
```

Check GitHub releases for breaking changes before upgrading:
https://github.com/gitroomhq/postiz-app/releases

---

## Configuration Reference

| Value | Default | Description |
|-------|---------|-------------|
| `image.tag` | `v2.21.4` | Image tag to deploy |
| `urls.frontend` | `https://postiz.helixstax.net` | Public URL |
| `storageProvider` | `local` | `local`, `cloudflare`, or `minio` |
| `oauth.enabled` | `false` | Enable Zitadel SSO |
| `email.disableRegistration` | `false` | Disable public signup |
| `nodeSelector` | `workload: forge` | Forge node (64GB RAM) |
| `resources.limits.memory` | `1Gi` | Memory limit |

---

## Known Limitations

- **No Temporal**: The docker-compose includes a Temporal workflow stack. This
  chart does NOT deploy Temporal — Postiz operates in standalone mode without
  it. Temporal is only required for advanced scheduling workflows; basic
  post scheduling works without it.

- **Single replica**: Postiz is not designed for horizontal scaling with
  local file storage. If switching to MinIO, multiple replicas are safe.

- **CNPG Database object**: The `cnpg-database.yaml` uses the CNPG `Database`
  CRD. If your CNPG operator version is older than v1.22, this CRD may not
  exist. In that case, manually create the database:
  ```sql
  -- Run via kubectl exec into the CNPG pod
  CREATE USER postiz_user WITH PASSWORD '<password>';
  CREATE DATABASE postiz OWNER postiz_user;
  ```
  Then create the `postiz-db-credentials` secret manually with the connection
  string.

---

## References

- [Postiz GitHub](https://github.com/gitroomhq/postiz-app)
- [Postiz Docs](https://docs.postiz.com)
- [Environment variables](https://github.com/gitroomhq/postiz-app/blob/main/.env.example)
- [Releases](https://github.com/gitroomhq/postiz-app/releases)
