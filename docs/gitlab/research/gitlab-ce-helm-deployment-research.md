# GitLab CE Helm Deployment Research
**Prepared by**: Remy Alcazar (stax-preparer)
**Date**: 2026-03-26
**Tier**: Deep Dive (7+ sources, novel integration pattern, security-sensitive)

---

## 1. Executive Summary

GitLab CE can be deployed on the Helix Stax K3s cluster via Helm chart (version 9.x, GitLab 18.x), with all bundled stateful services replaced by existing cluster infrastructure (CloudNativePG, Valkey, MinIO). The chart has first-class Traefik support — setting `global.ingress.provider: traefik` generates IngressRoute and IngressRouteTCP objects natively. The minimum viable deployment on the forge node (64GB RAM, i7-7700) requires approximately 8–12GB RAM after disabling non-essential subcharts. The recommended CI/CD architecture is **GitLab CI (build/test) + existing ArgoCD (deploy)** — not the GitLab Agent for Kubernetes, which is pull-based via Flux and would require replacing Devtron's ArgoCD. Devtron uninstall is clean via four sequential Helm/kubectl commands, but requires pre-migration steps to orphan ArgoCD applications before removal. Harbor should be retained alongside GitLab Registry unless vulnerability scanning is required at registry level.

---

## 2. Requirements Analysis

### Functional Requirements
- Replace Devtron as the primary CI/CD interface for Helix Stax
- Use existing CloudNativePG PostgreSQL (avoids second database cluster)
- Use existing Valkey instance instead of bundled Redis
- Use existing MinIO for object storage (artifacts, LFS, uploads, registry images)
- Use Traefik v3 IngressRoute (not nginx) for ingress
- Use Cloudflare Origin CA (no cert-manager)
- Deploy GitLab Runner with Kubernetes executor for CI jobs
- Preserve all currently running workloads during migration
- Deploy on forge node to avoid impacting heart (platform workloads)

### Non-Functional Requirements
- Single-team deployment (Helix Stax, ~1-3 users)
- Fit within forge node resources (64GB RAM, i7-7700 4-core HT, 480GB SSD)
- No cert-manager dependency
- No Let's Encrypt dependency
- Internal domain: `gitlab.helixstax.net`
- All secrets via Sealed Secrets (planned)

---

## 3. Technical Research

### 3.1 GitLab Helm Chart Version

| Item | Value |
|------|-------|
| Latest chart version | 9.10.1 |
| Corresponding GitLab version | 18.10.1 |
| Chart repo | `https://charts.gitlab.io/` |
| Add repo | `helm repo add gitlab https://charts.gitlab.io/` |
| CE edition flag | `--set global.edition=ce` |

The chart version does NOT match the GitLab version. Breaking changes can be introduced in the chart independently.

**Critical deprecation**: From GitLab 19.0, the bundled Bitnami PostgreSQL and Redis subcharts will be removed. This enforces what we are already planning: external PostgreSQL and Redis for all deployments.

### 3.2 Resource Requirements

#### Official Minimum (Full Deployment)
| Configuration | CPU | RAM | Notes |
|--------------|-----|-----|-------|
| Default production | 8 vCPU | 30 GB | Default Helm chart values |
| Reduced (non-prod) | 3 vCPU | 6 GB | From minikube minimal values |
| Small GKE example | 3 vCPU | 12 GB | Official minimal GKE example |

**Forge node capacity**: i7-7700 = 4 cores / 8 threads, 64GB RAM, 2x480GB RAID 1 — this comfortably fits a minimal GitLab deployment alongside GitLab Runner.

#### Per-Component Resource Requests (Default)
| Component | CPU Request | RAM Request | Replicas (default) |
|-----------|-------------|-------------|-------------------|
| Webservice | 300m per pod | 1.4 GB per worker (2 workers = 2.8 GB) | 2 |
| Sidekiq | 100m | 600 MB | 1 |
| Gitaly | 100m | 200 MB | 1 |
| KAS | 100m | 256 MB | 2 |
| Registry | Variable | Variable | 2–10 (HPA) |
| GitLab Shell | Low | Low | 1 |
| Migrations | Low | Low | Job (runs once) |
| Toolbox | Low | Low | 1 |

**For forge single-node deployment**: Set `replicaCount: 1` on all services, `minReplicas: 1` on HPAs, disable KAS (not needed without GitLab Agent), disable Mattermost, disable Pages, set `workerProcesses: 1` on Webservice. Expected RAM usage: **8–12 GB** for GitLab itself, leaving 50+ GB for GitLab Runner job pods.

### 3.3 Subcharts — What Can Be Disabled

#### Bundled Infrastructure (MUST disable for external services)
| Subchart | Disable Setting | Replace With |
|----------|----------------|-------------|
| PostgreSQL | `postgresql.install: false` | CloudNativePG |
| Redis | `redis.install: false` | Valkey |
| MinIO | `global.minio.enabled: false` | Existing MinIO |
| nginx-ingress | `nginx-ingress.enabled: false` | Traefik (already installed) |
| cert-manager | `certmanager.install: false` + `global.ingress.configureCertmanager: false` | Cloudflare Origin CA |
| Prometheus | `prometheus.install: false` (default already false) | kube-prometheus-stack |

#### Optional GitLab Features (disable for minimal deployment)
| Component | Disable Setting | Impact |
|-----------|----------------|--------|
| KAS (Agent Server) | `global.kas.enabled: false` | Disables GitLab Agent for Kubernetes |
| GitLab Runner | `gitlab-runner.install: false` | Install separately via own Helm chart |
| GitLab Pages | `gitlab.gitlab-pages.enabled: false` | No static site hosting |
| Spamcheck | `gitlab.spamcheck.enabled: false` | No spam detection |
| Mailroom | `gitlab.mailroom.enabled: false` | No reply-by-email |
| Praefect | Not needed | Only needed for Gitaly HA |
| GitLab Exporter | Optional | Prometheus metrics (keep if using kube-prometheus-stack) |

Note: **Mattermost is NOT included in the Helm chart** — it was only in the Omnibus package. No action needed.

### 3.4 External PostgreSQL (CloudNativePG)

**PostgreSQL version compatibility**:
- GitLab 18.x: PostgreSQL 16.5–17.x (CloudNativePG supports both)
- Current CNPG in cluster: verify version, but CNPG 1.x supports PG 14–17

**Required setup**:
1. Create a CNPG Cluster object with database `gitlabhq_production`
2. Create database user `gitlab` as owner
3. Enable required extensions: `amcheck`, `pg_trgm`, `btree_gist`
   - Either grant superuser to the `gitlab` user, or create extensions manually as superuser
4. Create Kubernetes Secret with the password

**Helm values**:
```yaml
postgresql:
  install: false

global:
  psql:
    host: "<cnpg-service-name>.<namespace>.svc.cluster.local"
    port: 5432
    database: gitlabhq_production
    username: gitlab
    password:
      secret: gitlab-postgresql-password
      key: postgres-password
```

**CNPG bootstrap example**:
```yaml
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: gitlab-postgres
  namespace: gitlab
spec:
  instances: 1
  postgresql:
    parameters:
      shared_preload_libraries: "pg_trgm"
  bootstrap:
    initdb:
      database: gitlabhq_production
      owner: gitlab
      postInitSQL:
        - CREATE EXTENSION IF NOT EXISTS amcheck;
        - CREATE EXTENSION IF NOT EXISTS pg_trgm;
        - CREATE EXTENSION IF NOT EXISTS btree_gist;
  storage:
    size: 20Gi
```

### 3.5 External Redis/Valkey

GitLab officially supports Valkey as a Redis-compatible replacement. Status: **Beta** as of GitLab 17–18.

**Redis version requirement**: Redis 6.x or 7.x. Valkey 7.x is compatible.

**Helm values**:
```yaml
redis:
  install: false

global:
  redis:
    host: "<valkey-service>.<namespace>.svc.cluster.local"
    port: 6379
    auth:
      enabled: true
      secret: gitlab-valkey-secret
      key: redis-password
```

**Valkey compatibility note**: Valkey support is marked beta in GitLab documentation. For production, monitor for issues. Alternatively, deploy a dedicated Redis instance alongside existing Valkey if stability is required.

### 3.6 External Object Storage (MinIO)

GitLab offloads these data types to object storage:
- LFS (large files)
- CI job artifacts
- User uploads
- Package files
- External diffs
- Terraform state
- Dependency proxy
- Docker Registry images
- Backups

**Required MinIO buckets** (one per type — sharing buckets breaks backup/restore):
```
gitlab-artifacts
gitlab-lfs
gitlab-uploads
gitlab-packages
gitlab-external-diffs
gitlab-terraform-state
gitlab-dependency-proxy
gitlab-registry
gitlab-backups
```

**Connection secret format** (S3-compatible):
```yaml
# Create as kubectl secret from file
[default]
access_key = <MINIO_ACCESS_KEY>
secret_key = <MINIO_SECRET_KEY>
bucket_location = us-east-1
host_base = minio.helixstax.net
host_bucket = minio.helixstax.net/%(bucket)
use_https = True
```

**Helm values (consolidated)**:
```yaml
global:
  minio:
    enabled: false
  appConfig:
    object_store:
      enabled: true
      proxy_download: true
      connection:
        secret: gitlab-minio-connection
        key: connection
    artifacts:
      bucket: gitlab-artifacts
    lfs:
      bucket: gitlab-lfs
    uploads:
      bucket: gitlab-uploads
    packages:
      bucket: gitlab-packages
    externalDiffs:
      enabled: true
      bucket: gitlab-external-diffs
    terraformState:
      enabled: true
      bucket: gitlab-terraform-state
    dependencyProxy:
      bucket: gitlab-dependency-proxy
  registry:
    bucket: gitlab-registry
```

### 3.7 Traefik Ingress Integration

GitLab has **first-class Traefik support** in the Helm chart. Setting `global.ingress.provider: traefik` triggers:
1. Native Kubernetes Ingress objects are translated to IngressRoute by Traefik automatically
2. IngressRouteTCP is generated for GitLab Shell (Git over SSH)

**Required Helm values**:
```yaml
nginx-ingress:
  enabled: false

certmanager:
  install: false

global:
  ingress:
    enabled: true
    provider: traefik
    class: traefik
    configureCertmanager: false
    tls:
      enabled: true
      secretName: gitlab-wildcard-tls  # Cloudflare Origin CA secret
  hosts:
    domain: helixstax.net
    https: true
    gitlab:
      name: gitlab.helixstax.net
    registry:
      name: registry.helixstax.net
    kas:
      name: kas.helixstax.net  # omit if KAS disabled
```

**SSH/TCP routing**: When `global.ingress.provider: traefik`, the GitLab Shell chart creates an IngressRouteTCP automatically. Traefik must expose port 22 (or 2222). Add to Traefik Helm values:
```yaml
ports:
  gitlab-shell:
    expose: true
    port: 2222
    exposedPort: 22
    protocol: TCP
```

**Known issue**: There is an open GitLab issue (#5244) regarding SSH/TCP ingress with Traefik not working in all configurations. If SSH over port 22 is not critical, disabling gitlab-shell (`gitlab.gitlab-shell.enabled: false`) is an option — users can clone over HTTPS only.

**TLS with Cloudflare Origin CA**: Create the wildcard TLS secret before deploying:
```bash
kubectl create secret tls gitlab-wildcard-tls \
  --cert=cloudflare-origin.crt \
  --key=cloudflare-origin.key \
  -n gitlab
```

---

## 4. GitLab Runner on K3s

### 4.1 Deployment Method

Deploy as a **separate Helm release** (not via `gitlab-runner.install: true` in the main chart). This allows independent upgrades and placement on forge.

```bash
helm repo add gitlab https://charts.gitlab.io/
helm upgrade --install gitlab-runner gitlab/gitlab-runner \
  --namespace gitlab-runner \
  --create-namespace \
  -f gitlab-runner-values.yaml
```

### 4.2 Kubernetes Executor vs Docker Executor

| Aspect | Kubernetes Executor | Docker Executor |
|--------|--------------------|--------------------|
| How it runs | Creates a K8s pod per CI job | Runs Docker containers on runner host |
| Where it runs | Any K8s node (scheduling) | Only on the runner host machine |
| Isolation | Pod-level | Container-level |
| Resource control | K8s requests/limits per job | Docker resource limits |
| Recommended for K8s | **Yes** | No (requires Docker socket access) |
| Concurrency | Auto-scales via pod scheduling | Limited by host |

**Recommendation**: Use Kubernetes executor. It creates job pods in the `gitlab-runner` namespace and auto-schedules them across the cluster. Forge's 64GB RAM makes it ideal for heavy build jobs.

### 4.3 Key Runner Values

```yaml
gitlabUrl: https://gitlab.helixstax.net

rbac:
  create: true

runnerToken: "<token-from-gitlab-ui>"

runners:
  config: |
    [[runners]]
      [runners.kubernetes]
        namespace = "gitlab-runner"
        image = "ubuntu:22.04"
        cpu_request = "500m"
        memory_request = "512Mi"
        cpu_limit = "2"
        memory_limit = "4Gi"
        helper_cpu_request = "100m"
        helper_memory_request = "128Mi"
        helper_memory_limit = "256Mi"
        service_account = "gitlab-runner"
        pull_policy = ["if-not-present"]

nodeSelector:
  workload: forge

tolerations: []
```

### 4.4 Resource Requirements (Runner itself)
- Runner controller pod: ~100m CPU, 128MB RAM
- Per CI job pod: configurable — recommend 500m CPU / 512MB RAM minimum, 2 CPU / 4GB RAM limit
- Forge node provides ample headroom for 10+ concurrent builds

---

## 5. GitLab CI/CD for Helm Deployments

### 5.1 .gitlab-ci.yml Pattern (GitLab CI + ArgoCD)

The recommended pattern for Helix Stax:
1. **GitLab CI**: build Docker image, push to GitLab Registry (or Harbor)
2. **GitLab CI**: update `values.yaml` in the Helm repo with the new image tag
3. **ArgoCD**: detects the values.yaml change, syncs the cluster

```yaml
# .gitlab-ci.yml
stages:
  - build
  - update-manifest

variables:
  IMAGE: registry.helixstax.net/$CI_PROJECT_PATH:$CI_COMMIT_SHA

build:
  stage: build
  image: docker:24
  services:
    - docker:24-dind
  script:
    - docker build -t $IMAGE .
    - docker push $IMAGE

update-helm-values:
  stage: update-manifest
  image: alpine/git:latest
  script:
    - git clone https://gitlab-ci-token:${CI_JOB_TOKEN}@gitlab.helixstax.net/helix/helm-manifests.git
    - cd helm-manifests
    - sed -i "s|image.tag:.*|image.tag: \"$CI_COMMIT_SHA\"|" charts/myapp/values.yaml
    - git config user.email "ci@helixstax.net"
    - git config user.name "GitLab CI"
    - git add -A
    - git commit -m "chore: update image to $CI_COMMIT_SHA [skip-ci]"
    - git push
  only:
    - main
```

**Anti-infinite-loop**: The `[skip-ci]` tag in the commit message prevents GitLab from re-triggering CI on the values update commit.

### 5.2 Triggering Deploys on Values File Changes Only

```yaml
# Deploy only when helm/values/ directory changes
deploy:
  rules:
    - changes:
        - helm/values/**
      when: always
    - when: never
```

### 5.3 GitLab Agent for Kubernetes vs ArgoCD

| Aspect | GitLab Agent (KAS) | Devtron's ArgoCD | Standalone ArgoCD |
|--------|-------------------|------------------|-------------------|
| GitOps model | Pull (via Flux) | Push (Devtron-managed) | Pull |
| Already in cluster | No | Yes (embedded in Devtron) | No |
| UI | GitLab UI | Devtron UI + ArgoCD UI | ArgoCD UI |
| Helm support | Via Flux HelmRelease | Native | Native |
| Secret handling | Flux + Sealed Secrets | Native K8s secrets | Sealed Secrets, ESO |
| Replaces Devtron | Partially | N/A | Fully |
| Resource overhead | KAS: 256MB x2 + Flux | Already installed | Moderate |
| Maturity | Production (Flux recommended) | Production | Production |

**Recommendation for Helix Stax**: Keep ArgoCD (currently embedded in Devtron) running as a standalone deployment after Devtron removal. GitLab CI handles build/test; ArgoCD handles deploy. This is the dominant pattern in the GitOps ecosystem and avoids Flux complexity.

**Do NOT use GitLab Agent for Kubernetes** unless the team wants to consolidate on GitLab-native tooling and is willing to adopt Flux for CD. This would increase architectural complexity significantly.

---

## 6. GitLab Container Registry vs Harbor

### 6.1 GitLab Registry Capabilities
| Feature | GitLab CE Registry | Harbor |
|---------|-------------------|--------|
| OCI image support | Yes (GitLab 16.6+) | Yes |
| OCI Helm chart storage | Yes (via OCI push) | Yes |
| Container vulnerability scanning | Yes (via CI pipeline scan) | Yes (built-in, on-push) |
| Image replication | No (CE limitation) | Yes |
| Image signing (Cosign) | Yes (GitLab 17.1+) | Yes |
| Proxy cache | Via Dependency Proxy | Yes |
| RBAC granularity | Project-level | Fine-grained (robot accounts, etc.) |
| Garbage collection | Online GC (requires metadata DB) | Yes |
| Integrated with CI/CD | Tight GitLab integration | Requires configuration |

### 6.2 Recommendation
**Keep Harbor alongside GitLab Registry** for the following reasons:
- Harbor provides on-push vulnerability scanning (no CI job required)
- Harbor has superior image replication for multi-cluster scenarios
- Harbor has more granular RBAC (robot accounts for Kubernetes pull secrets)
- GitLab Registry is better for internal CI artifacts (images built and consumed within GitLab pipelines)

**Pattern**: Use GitLab Registry for CI-built images; use Harbor as the production registry with proxy cache, scanning, and replication.

---

## 7. Migration Plan: Devtron to GitLab

### 7.1 Pre-Migration (Before Any Uninstall)

**Phase A: Inventory**
1. List all ArgoCD Applications managed by Devtron: `kubectl get applications -n devtroncd`
2. Export all ArgoCD Application manifests: `kubectl get applications -n devtroncd -o yaml > argocd-apps-backup.yaml`
3. Note all Helm chart deployments managed via Devtron dashboard
4. Document all environment variables, secrets, and Helm values currently configured in Devtron

**Phase B: Decouple ArgoCD from Devtron**
Devtron bundles ArgoCD in the `devtroncd` namespace. The goal is to run ArgoCD standalone BEFORE removing Devtron.

Option 1 (Preferred): Install standalone ArgoCD in a new namespace (`argocd`) and migrate Applications there before Devtron removal.
Option 2: Extract Devtron's ArgoCD installation and keep it running after Devtron removal.

**Important**: ArgoCD Applications have a finalizer `resources-finalizer.argocd.argoproj.io`. If ArgoCD is removed with this finalizer active, it will cascade-delete all managed resources. Remove the finalizer from all apps before proceeding:
```bash
# Remove finalizer from all ArgoCD apps (preserves K8s resources)
kubectl get applications -n devtroncd -o name | \
  xargs -I{} kubectl patch {} -n devtroncd \
  --type=merge -p '{"metadata":{"finalizers":[]}}'
```

**Phase C: Set Up GitLab First**
Deploy GitLab CE on forge node BEFORE touching Devtron. This ensures CI/CD capability exists before the old system is removed. Test GitLab end-to-end:
- Source code imported
- CI pipelines running
- Container Registry working
- GitLab Runner connected

### 7.2 Devtron Uninstall Sequence

After GitLab is verified working:

```bash
# Step 1: Remove all ArgoCD application finalizers (preserves workloads)
kubectl get applications -n devtroncd -o name | \
  xargs -I{} kubectl patch {} -n devtroncd \
  --type=merge -p '{"metadata":{"finalizers":[]}}'

# Step 2: Uninstall Devtron Helm release
helm uninstall devtron --namespace devtroncd

# Step 3: Remove Devtron CRDs
kubectl delete -n devtroncd -f \
  https://raw.githubusercontent.com/devtron-labs/charts/main/charts/devtron/crds/crd-devtron.yaml

# Step 4: Remove Argo Workflows (used by Devtron CI)
kubectl delete -n argo -f \
  https://raw.githubusercontent.com/devtron-labs/devtron/main/manifests/yamls/workflow.yaml

# Step 5: Delete Devtron namespaces
kubectl delete ns devtroncd devtron-cd devtron-ci devtron-demo argo
```

**Note**: Steps 3–5 do NOT affect workloads in application namespaces (monitoring, database, identity, etc.). Only Devtron's own namespaces are removed.

### 7.3 Standalone ArgoCD Deployment (Post-Devtron)

Deploy ArgoCD standalone to manage existing Helm workloads going forward:

```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm upgrade --install argocd argo/argo-cd \
  --namespace argocd \
  --create-namespace \
  -f argocd-values.yaml
```

Recreate the ArgoCD Application resources from the backup, pointing to the appropriate Git repos.

### 7.4 Migration Order of Operations (Zero-Downtime)

```
Week 1: Deploy GitLab on forge, import repos, configure runners
Week 2: Set up GitLab CI pipelines for all active repos
Week 3: Test full build→push→ArgoCD deploy cycle
Week 4: Export Devtron ArgoCD apps, deploy standalone ArgoCD
         Remove ArgoCD finalizers from Devtron apps
         Migrate ArgoCD apps to standalone ArgoCD namespace
Week 5: Uninstall Devtron (all workloads already managed by standalone ArgoCD)
```

### 7.5 Git Repository Migration: GitHub to GitLab

**Option A (Recommended): Pull Mirroring + Gradual Migration**

GitLab CE supports **push mirroring** natively (mirror FROM GitLab TO GitHub). However, **pull mirroring** (FROM GitHub INTO GitLab) is a Premium feature.

For CE: Use the GitLab "Import" feature to do a one-time import of repos with full history. Then manually update remotes.

```bash
# One-time import via GitLab UI:
# New Project → Import Project → GitHub
# Provide GitHub PAT with repo read permissions

# After import, update local git remotes:
git remote set-url origin https://gitlab.helixstax.net/helix/reponame.git
```

**Option B: Keep GitHub as source, GitLab as CI only**
Keep GitHub for source code hosting. Configure GitLab as a CI/CD runner that triggers on GitHub webhooks. This avoids the repo migration entirely but requires GitLab mirroring or webhook integration.

**Option C: Full Migration**
Import all repos to GitLab, disable GitHub, update all developer remotes and any CI/CD integrations.

---

## 8. GitLab + Sealed Secrets + ArgoCD Pattern

### 8.1 Recommended Architecture

```
Developer → GitLab (source) → GitLab CI (build/test) → GitLab Registry (images)
                                     ↓
                          Update helm/values.yaml in manifest repo
                                     ↓
                          ArgoCD watches manifest repo (pull)
                                     ↓
                          ArgoCD syncs K8s cluster
                                     ↓
                          Sealed Secrets controller decrypts secrets
```

### 8.2 Sealed Secrets Integration

Sealed Secrets controller runs in-cluster. Secrets are encrypted with the cluster's public key and stored as `SealedSecret` resources in Git alongside manifests.

**Workflow**:
```bash
# Install Sealed Secrets controller
helm repo add sealed-secrets https://bitnami-labs.github.io/sealed-secrets
helm upgrade --install sealed-secrets sealed-secrets/sealed-secrets \
  --namespace kube-system

# Seal a secret
kubectl create secret generic my-secret \
  --from-literal=password=mysecretvalue \
  --dry-run=client -o yaml | \
  kubeseal --format yaml > my-sealed-secret.yaml

# Commit my-sealed-secret.yaml to Git (safe — encrypted)
# ArgoCD deploys SealedSecret → controller creates K8s Secret
```

### 8.3 GitLab CI Secret Injection

For secrets needed during CI builds (registry credentials, deploy tokens):
- Store in GitLab CI/CD Variables (not committed to Git)
- Use masked variables for sensitive values
- Use protected variables to limit to specific branches

### 8.4 Decision: GitLab CI + ArgoCD vs GitLab Agent

| Scenario | Use GitLab CI + ArgoCD | Use GitLab Agent + Flux |
|----------|----------------------|------------------------|
| Prefer GitOps pull model | Yes | Yes (more native) |
| Team already knows ArgoCD | Yes | |
| Want single GitLab-native toolchain | | Yes |
| Want minimal extra components | Yes (ArgoCD already present) | |
| Need cluster-to-cluster GitOps | | Yes |

**For Helix Stax**: GitLab CI + ArgoCD is the right choice. ArgoCD is already deployed (via Devtron), the team knows it, and keeping GitLab Agent disabled saves 512MB RAM and reduces complexity.

---

## 9. Resource Optimization: Minimal GitLab CE on Forge

### 9.1 Components to Disable for Minimal Deployment

```yaml
# Disable all bundled infrastructure
postgresql:
  install: false
redis:
  install: false
global:
  minio:
    enabled: false
nginx-ingress:
  enabled: false
certmanager:
  install: false
  rbac:
    create: false
prometheus:
  install: false

# Disable optional GitLab features
global:
  kas:
    enabled: false  # No GitLab Agent needed

gitlab:
  # Disable features not needed for small team
  gitlab-pages:
    enabled: false
  spamcheck:
    enabled: false
  mailroom:
    enabled: false  # Only if reply-by-email not needed

# Install Runner separately
gitlab-runner:
  install: false
```

### 9.2 Resource Tuning for Small Deployment

```yaml
gitlab:
  webservice:
    replicaCount: 1
    minReplicas: 1
    maxReplicas: 2
    workerProcesses: 1  # Reduces from 2 (saves ~1.4GB RAM)
    resources:
      requests:
        cpu: 300m
        memory: 1.5Gi
      limits:
        cpu: 2
        memory: 3Gi

  sidekiq:
    replicaCount: 1
    minReplicas: 1
    resources:
      requests:
        cpu: 100m
        memory: 600Mi

  gitaly:
    replicaCount: 1
    resources:
      requests:
        cpu: 100m
        memory: 200Mi

  gitlab-shell:
    replicaCount: 1
    resources:
      requests:
        cpu: 100m
        memory: 100Mi

  migrations:
    resources:
      requests:
        cpu: 100m
        memory: 200Mi

  toolbox:
    resources:
      requests:
        cpu: 50m
        memory: 100Mi
```

### 9.3 Node Placement on Forge

Use `nodeSelector` or `nodeAffinity` to pin all GitLab pods to the forge node:

```yaml
global:
  nodeSelector:
    workload: forge
```

Or use tolerations if forge has taints. This prevents GitLab from scheduling onto heart (platform workloads) or vault.

### 9.4 Estimated Total RAM for Minimal Deployment

| Component | Estimated RAM |
|-----------|--------------|
| Webservice (1 pod, 1 worker) | ~1.5 GB |
| Sidekiq | ~600 MB |
| Gitaly | ~500 MB |
| GitLab Shell | ~100 MB |
| Registry | ~256 MB |
| Toolbox | ~100 MB |
| Migrations (transient) | ~200 MB |
| **Total** | **~3.3 GB** |
| With overhead + GitLab Runner pods | **~8–12 GB** |

Forge has 64GB RAM — there is substantial headroom.

---

## 10. Dependency Map

### Internal Dependencies
| Dependency | Version | Status | Notes |
|------------|---------|--------|-------|
| CloudNativePG | Running | Available | Need dedicated `gitlabhq_production` DB |
| Valkey | Ready to deploy | Deploy first | Beta support in GitLab |
| MinIO | Needs prerequisites | Deploy first | Need 9 buckets |
| Traefik v3 | Running | Available | Set `provider: traefik` |
| Sealed Secrets | Planned | Not yet deployed | Deploy before GitLab for secrets |
| kube-prometheus-stack | Running | Available | Set `prometheus.install: false` |
| Harbor | Running | Available | Keep for production registry |

### External Dependencies
| Dependency | Notes |
|------------|-------|
| Cloudflare Origin CA cert | Must exist as K8s Secret before deploy |
| GitLab Helm repo | `https://charts.gitlab.io/` |
| GitLab Runner Helm repo | Same repo |
| GitHub (source repos) | Migration or mirroring needed |

---

## 11. Compatibility Matrix

| Component | Version | GitLab 18.x Compatible | Notes |
|-----------|---------|------------------------|-------|
| K3s | v1.32.3 | Yes | Within supported range |
| Traefik | v3.x | Yes | First-class support |
| CloudNativePG | Current | Yes | PG 16–17 required for GitLab 18.x |
| Valkey | 7.x | Beta | Test before production |
| MinIO | Current | Yes | S3-compatible |
| Helm | 3.x / 4.x | Yes | Helm 3 EOL July 2026 |
| Sealed Secrets | Current | Yes | Standard K8s controller |
| ArgoCD | 2.x | Yes | Standard GitOps tool |
| AlmaLinux 9.7 | OS | Yes | Not relevant (containerized) |
| Flannel VXLAN | CNI | Yes | Standard CNI |

---

## 12. Security Considerations

### 12.1 Authentication Integration with Zitadel
GitLab supports OIDC/SAML SSO. Configure Zitadel as the OIDC provider:
- Create GitLab application in Zitadel with Authorization Code flow
- Configure in GitLab: `global.appConfig.omniauth` settings
- Users authenticate via Zitadel; GitLab maps to local accounts

### 12.2 Secret Management
- All GitLab Helm secrets (PostgreSQL password, Valkey password, MinIO keys) via Sealed Secrets
- Cloudflare Origin CA private key via Sealed Secrets or pre-created Secret
- GitLab Runner token via Sealed Secrets
- GitLab CI/CD Variables for runtime secrets (not in Git)
- Never store unencrypted secrets in the manifest Git repo

### 12.3 Registry Security
- GitLab Registry requires auth — all pulls need valid credentials
- Create Kubernetes pull secrets (imagePullSecrets) for all namespaces that pull from GitLab Registry
- Harbor provides additional scanning layer — keep for production images

### 12.4 Gitaly (Git Storage) Security
- Gitaly stores bare Git repos; default storage via PVC on forge
- Consider MinIO-backed backup of Gitaly data via Toolbox backup job
- Gitaly runs over mTLS internally when configured

### 12.5 Network Security
- GitLab communicates internally via K3s service network
- Only Webservice, Registry, and KAS (if enabled) exposed via Traefik
- GitLab Shell (SSH) exposed via IngressRouteTCP or NodePort
- Consider CrowdSec integration for Traefik to rate-limit git clones

### 12.6 Cloudflare Zero Trust
- GitLab admin interface (`/admin`) should be behind Cloudflare Access policy
- CI/CD webhooks should be allowed through — whitelist Cloudflare IPs
- SSH (port 22) bypasses Cloudflare proxy — must be accessible directly or via tunnel

---

## 13. Recommendations (Prioritized)

### Priority 1: Pre-Deployment Prerequisites
1. **Deploy Valkey** (required before GitLab)
2. **Deploy MinIO** with 9 GitLab buckets pre-created
3. **Create CNPG cluster** for `gitlabhq_production` with required extensions
4. **Install Sealed Secrets controller** for secret management
5. **Create Cloudflare Origin CA secret** in `gitlab` namespace

### Priority 2: GitLab Deployment
6. Deploy GitLab CE with all bundled services disabled (PostgreSQL, Redis, MinIO, nginx, cert-manager)
7. Pin all pods to forge node via `nodeSelector: workload: forge`
8. Set replicas to 1, workerProcesses to 1 for minimal footprint
9. Disable KAS, Pages, Spamcheck, Mailroom
10. Install GitLab Runner separately with Kubernetes executor

### Priority 3: CI/CD Pipeline Migration
11. Import GitHub repos to GitLab (full history via import tool)
12. Create `.gitlab-ci.yml` for each active repo
13. Test build → push to GitLab Registry cycle
14. Set up ArgoCD Application resources pointing to manifest repos

### Priority 4: Devtron Migration
15. Remove ArgoCD finalizers from Devtron-managed apps
16. Deploy standalone ArgoCD in `argocd` namespace
17. Migrate ArgoCD Application resources to standalone ArgoCD
18. Uninstall Devtron using the 5-command sequence
19. Verify all workloads still running after Devtron removal

### Priority 5: Post-Migration
20. Configure Zitadel OIDC SSO for GitLab
21. Set up Sealed Secrets for all GitLab-managed secrets
22. Configure CrowdSec integration for Traefik/GitLab
23. Set up Velero backup job for Gitaly PVC

### Not Recommended
- Do NOT use GitLab Agent for Kubernetes (KAS) — adds complexity, requires Flux, replaces working ArgoCD
- Do NOT keep GitLab Registry as a Harbor replacement — keep both for their distinct purposes
- Do NOT use GitLab's bundled PostgreSQL or Redis even for development — external services are already available

---

## 14. Open Questions for Architect

1. **Valkey beta risk**: Is beta Redis/Valkey support acceptable, or should a dedicated Redis 7.x instance be deployed alongside Valkey? Low risk for small team, but worth deciding before deployment.

2. **SSH access**: Does Helix Stax need Git over SSH (port 22)? If not, GitLab Shell can be disabled entirely and all clones done over HTTPS. This avoids the known Traefik TCP ingress issue (#5244).

3. **Gitaly storage size**: How large are the Git repos that will be hosted? Gitaly PVC needs to be sized appropriately. Start with 50Gi and monitor.

4. **GitLab Registry vs Harbor**: Should the GitLab Registry serve internal CI images (build once, deploy within cluster), or should Harbor be the single registry? Hybrid is recommended but adds cognitive overhead.

5. **Pull mirroring**: Pull mirroring from GitHub to GitLab is a Premium feature (not CE). If bi-directional sync is needed, a workaround (webhook + git push, or third-party tool) is required.

6. **Devtron timing**: Should Devtron be removed immediately after GitLab is running, or maintained in parallel during a 2–4 week validation period? Recommend parallel operation minimum 1 week.

7. **ArgoCD namespace**: Devtron's ArgoCD runs in `devtroncd`. A standalone ArgoCD would run in `argocd`. The migration requires re-pointing all ArgoCD Applications. Are there any ArgoCD Applications that should be decommissioned rather than migrated?

8. **Forge node network**: The forge node is in Germany (138.201.131.157). Are there latency considerations for Git operations when developers are in the US? GitLab on forge would be fine for CI (in-cluster) but possibly slower for push/pull from developer machines.

---

## Sources

- [GitLab Helm Chart Documentation](https://docs.gitlab.com/charts/)
- [GitLab Helm Installation](https://docs.gitlab.com/charts/installation/)
- [External PostgreSQL Configuration](https://docs.gitlab.com/charts/advanced/external-db/)
- [External Redis Configuration](https://docs.gitlab.com/charts/advanced/external-redis/)
- [External Object Storage](https://docs.gitlab.com/charts/advanced/external-object-storage/)
- [External Ingress Controller](https://docs.gitlab.com/charts/advanced/external-ingress/)
- [GitLab Traefik Support](https://docs.gitlab.com/charts/charts/traefik/)
- [GitLab Global Configuration](https://docs.gitlab.com/charts/charts/globals/)
- [GitLab Chart Command Line Options](https://docs.gitlab.com/charts/installation/command-line-options/)
- [GitLab Version Mappings](https://docs.gitlab.com/charts/installation/version_mappings/)
- [GitLab Installation Requirements](https://docs.gitlab.com/install/requirements/)
- [GitLab Runner Kubernetes Install](https://docs.gitlab.com/runner/install/kubernetes/)
- [GitLab Runner Kubernetes Executor](https://docs.gitlab.com/runner/executors/kubernetes/)
- [GitLab KAS Chart](https://docs.gitlab.com/charts/charts/gitlab/kas/)
- [GitLab Webservice Chart](https://docs.gitlab.com/charts/charts/gitlab/webservice/)
- [GitLab Agent for Kubernetes](https://docs.gitlab.com/user/clusters/agent/)
- [GitLab Container Registry](https://docs.gitlab.com/user/packages/container_registry/)
- [Repository Mirroring](https://docs.gitlab.com/user/project/repository/mirror/)
- [GitLab GitOps Secrets Management](https://about.gitlab.com/blog/gitops-with-gitlab-secrets-management/)
- [Devtron Uninstall Documentation](https://docs.devtron.ai/docs/setup/install/uninstall-devtron)
- [Traefik + GitLab Forum Discussion](https://forum.gitlab.com/t/gitlab-on-kubernetes-behind-traefk-ingressroutes-external-cert-manager/98019)
- [GitLab on Kubernetes Ultimate Guide (Glasskube)](https://dev.to/glasskube/gitlab-on-kubernetes-the-ultimate-deployment-guide-188b)
- [GitOps with GitLab CI + ArgoCD + Helm](https://medium.com/@ribeshshr/gitops-in-action-ci-cd-workflow-using-gitlab-helm-and-argocd-1b929870ba86)
