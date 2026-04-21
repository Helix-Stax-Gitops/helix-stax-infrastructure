# Devtron GitOps Helm App Research: bitnami/valkey

**Date**: 2026-03-26
**Researcher**: stax-preparer (Remy Alcazar)
**Task**: How to create a proper Devtron App for bitnami/valkey with Git-triggered CD

---

## 1. Executive Summary

Devtron's "Custom App" model (CI pipeline -> CD pipeline) is designed for source code you build into Docker images. It is **not the right tool** for deploying a third-party Helm chart like bitnami/valkey where there is no source code to build and no Docker image to produce.

The correct approach is the **Chart Store** — Devtron's purpose-built mechanism for deploying third-party Helm charts. However, the Chart Store has a critical limitation: it does **not** support reading Helm values from a Git repository or auto-triggering on Git push. Values must be entered inline (as YAML) or via pre-saved "Preset Values" templates inside Devtron.

The recommended solution for achieving **GitOps with Git-sourced values + auto-deploy on push** is to bypass Devtron's CD pipeline entirely and create an **ArgoCD Application CRD directly**. ArgoCD v2.6+ supports multi-source Applications that pull the chart from bitnami's Helm repo and values from a separate Git repo simultaneously, with auto-sync on Git commit.

**Primary recommendation**: Create a native ArgoCD `Application` manifest in the Git repo. This is GitOps by definition — it is the pattern ArgoCD was built for.

---

## 2. Requirements Analysis

### Functional Requirements
- Deploy bitnami/valkey to the `database` namespace
- Helm values sourced from `helm/valkey/values.yaml` in the Git repo
- Auto-deploy when values.yaml is updated and pushed to Git
- No CI/build pipeline (no Docker image to build — bitnami provides the image)
- CD pipeline manages the Helm release lifecycle

### Non-Functional Requirements
- GitOps: Git repo is the single source of truth
- Idempotent: Re-applying the same values produces no change
- Observable: Deployment status visible in Devtron dashboard (or ArgoCD UI)
- Rollback: Ability to roll back to a previous values.yaml commit

### Existing Assets
- Helm wrapper chart at `helix-stax-infrastructure/helm/valkey/`
  - `Chart.yaml`: wraps `bitnami/valkey` v2.x.x as a dependency
  - `values.yaml`: full production configuration (auth, resources, metrics, nodeSelector)
- bitnami chart repo already registered in ArgoCD (per task context)
- Git repo: `https://github.com/HelixStax/helix-stax-infrastructure` (private, PAT configured)

---

## 3. Technical Research

### 3.1 Devtron App Types

Devtron has two distinct app creation paths:

| Path | Purpose | CI Required | Chart Source |
|------|---------|-------------|--------------|
| **Custom App** | Source code -> Docker image -> deploy | Yes (build pipeline mandatory) | Devtron's own deployment chart types |
| **Chart Store** | Deploy third-party Helm chart | No | Any registered Helm repo |

**Custom App is the wrong path for Valkey.** The Devtron documentation explicitly states that the CD pipeline requires "A CI pipeline created in your workflow" as a prerequisite. There is no supported "CD only" mode within the Custom App workflow.

### 3.2 Chart Store: What It Can Do

The Chart Store deploys third-party Helm charts without a build step. Documented capabilities:

- Search charts from any registered Helm repository
- Select chart version
- Choose deployment method: Helm direct, GitOps via ArgoCD, or GitOps via FluxCD
- Configure values via:
  - Inline YAML edit
  - "Preset Values" (saved named templates within Devtron)
- Deploy immediately with one click

**Critical limitation confirmed by documentation**: Chart Store does **not** support values sourced from a Git repository file path. The "GitOps via ArgoCD" option stores the Devtron-managed manifests to a Git repo for tracking, but the values themselves are edited in Devtron's UI, not pulled from your Git repo. There is no webhook or auto-trigger mechanism that monitors a Git repo for values.yaml changes.

Consequence: If you use the Chart Store, updating `helm/valkey/values.yaml` in Git will **not** trigger a redeployment. You would need to manually edit the values in the Devtron UI and click Deploy each time.

### 3.3 Devtron "Deploy Image from External Service" — Not Applicable

This CI pipeline type receives Docker images via webhook from external CI systems (Jenkins, CircleCI, etc.). It is designed for containerized applications, not Helm chart deployments. It does not support triggering on Helm values file changes.

### 3.4 ArgoCD Multi-Source Application (Recommended Path)

ArgoCD v2.6 introduced multi-source Applications. This is the canonical pattern for:
- Chart sourced from a Helm repository (bitnami)
- Values sourced from a separate Git repository

The ArgoCD Application CRD spec:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: valkey
  namespace: devtroncd   # ArgoCD runs in devtroncd namespace
spec:
  project: default
  sources:
    # Source 1: The bitnami Helm chart
    - repoURL: 'https://charts.bitnami.com/bitnami'
      chart: valkey
      targetRevision: '2.*.*'
      helm:
        releaseName: valkey
        valueFiles:
          - '$values/helm/valkey/values.yaml'   # $values = root of the Git source below
    # Source 2: The Git repo containing values.yaml
    - repoURL: 'https://github.com/HelixStax/helix-stax-infrastructure'
      targetRevision: main
      ref: values   # Declares this source as a ref only (no path, no chart)
  destination:
    server: https://kubernetes.default.svc
    namespace: database
  syncPolicy:
    automated:
      prune: false
      selfHeal: true
    syncOptions:
      - CreateNamespace=false
```

**How it works:**
1. ArgoCD polls the Git repo every 3 minutes (default) for changes to `helm/valkey/values.yaml`
2. On change detected, ArgoCD re-runs `helm template` with the updated values
3. If the rendered manifests differ from live cluster state, ArgoCD syncs automatically
4. The bitnami chart itself is pinned by `targetRevision` — chart updates are controlled separately

**Auto-sync on Git push** can also be accelerated with an ArgoCD webhook from GitHub (eliminating the 3-minute polling delay). The webhook endpoint is: `https://<argocd-server>/api/webhook`

### 3.5 Existing Helm Wrapper Chart Analysis

The current `helm/valkey/` directory is a **wrapper chart** (Chart.yaml lists bitnami/valkey as a dependency). This is a valid pattern but has implications:

| Pattern | ArgoCD Approach | Pros | Cons |
|---------|----------------|------|------|
| **Wrapper chart** (current) | Point ArgoCD at `helm/valkey/` path in Git | Helm dependency resolution, can pin exact version | ArgoCD must run `helm dependency update` — requires `HELM_ENABLE_OCI` or chart museum; more complex |
| **Multi-source** (recommended) | Chart from bitnami, values from Git | Cleaner separation, no wrapper needed, simpler ArgoCD config | bitnami chart version pinning is in the Application spec, not Chart.yaml |

**Recommendation**: Use the multi-source approach and read `values.yaml` directly. The `Chart.yaml` wrapper is not needed for the ArgoCD path — it was likely created for `helm install` direct usage.

**Alternative**: ArgoCD can also use the wrapper chart approach by pointing `path: helm/valkey` at the Git repo, and ArgoCD will run `helm dependency update` automatically if the chart has dependencies. This works but requires the bitnami repo to be reachable at sync time.

### 3.6 Devtron + ArgoCD Relationship

Devtron bundles ArgoCD in the `devtroncd` namespace. Devtron uses ArgoCD as its GitOps engine internally. However:

- Devtron manages ArgoCD Applications for apps created through its UI
- You **can** create ArgoCD Applications directly via `kubectl apply` or ArgoCD UI alongside Devtron-managed apps
- Devtron will not interfere with manually created ArgoCD Applications
- The ArgoCD UI is accessible separately from the Devtron dashboard

**Verified from task context**: ArgoCD v3.3.4 is running in `devtroncd` namespace with the bitnami chart repo already registered as a Helm repository.

---

## 4. API Documentation

### 4.1 ArgoCD Application CRD Fields (Relevant Subset)

| Field | Type | Description |
|-------|------|-------------|
| `spec.sources` | array | Multi-source (v2.6+): list of source definitions |
| `sources[].repoURL` | string | Helm repo URL or Git repo URL |
| `sources[].chart` | string | Chart name (Helm repos only) |
| `sources[].targetRevision` | string | Chart version or Git branch/tag/SHA |
| `sources[].ref` | string | Declares a source as a named reference (Git only, no `path` or `chart`) |
| `sources[].helm.releaseName` | string | Name for the Helm release |
| `sources[].helm.valueFiles` | array | List of values files; `$values` resolves to root of `ref` source |
| `spec.destination.namespace` | string | Target namespace |
| `spec.syncPolicy.automated` | object | Enables auto-sync |
| `syncPolicy.automated.prune` | bool | Delete resources removed from Git (use `false` for stateful apps) |
| `syncPolicy.automated.selfHeal` | bool | Revert manual cluster changes |

### 4.2 ArgoCD Webhook Configuration (GitHub)

To trigger immediate sync on Git push (vs 3-minute polling):

1. In GitHub repo settings: Webhooks -> Add webhook
2. Payload URL: `https://argocd.helixstax.net/api/webhook` (or the ArgoCD server URL)
3. Content type: `application/json`
4. Secret: matches ArgoCD webhook secret (configured in `argocd-secret`)
5. Events: "Just the push event"

---

## 5. Dependency Map

| Dependency | Type | Version | Status |
|-----------|------|---------|--------|
| ArgoCD | Internal | v3.3.4 in devtroncd | Running |
| bitnami/valkey Helm chart | External | 2.x.x | Repo registered in ArgoCD |
| helix-stax-infrastructure Git repo | External | main branch | Private, PAT configured |
| `valkey-auth` secret | K8s | - | Must pre-exist in `database` namespace |
| `database` namespace | K8s | - | Must pre-exist |
| `local-path` StorageClass | K8s | - | Available (k3s default) |
| ServiceMonitor CRD | K8s | - | Available via kube-prometheus-stack |

---

## 6. Compatibility Matrix

| Component | Version | Multi-Source Support | Notes |
|-----------|---------|---------------------|-------|
| ArgoCD | v3.3.4 | Yes (added v2.6) | Fully supported |
| bitnami/valkey chart | 2.x.x | N/A | Helm chart, works as ArgoCD source |
| K3s | v1.32.3 | N/A | Standard K8s API |
| Devtron | bundled | N/A | ArgoCD runs alongside |
| `$values` ref pattern | ArgoCD 2.6+ | Required | v3.3.4 confirmed compatible |

---

## 7. Security Considerations

### 7.1 Git Repository Authentication
- The PAT for `HelixStax/helix-stax-infrastructure` is already configured in ArgoCD
- Verify the PAT has `contents: read` permission on the repo
- PAT is stored in ArgoCD's `argocd-repo-creds` or as a repo secret — do not add a second secret

### 7.2 Valkey Auth Secret
- `values.yaml` references `existingSecret: valkey-auth` — this secret must exist in `database` namespace before ArgoCD syncs
- The secret is NOT in Git (correct) — it must be created manually: `kubectl create secret generic valkey-auth -n database --from-literal=valkey-password=<PASSWORD>`
- If Valkey auth secret is missing at sync time, the Helm release will succeed but Valkey will fail to start

### 7.3 ArgoCD RBAC
- The Application will run under ArgoCD's service account
- ArgoCD has cluster-admin in the devtroncd namespace context — it can create resources in `database` namespace
- `spec.project: default` is fine; if using AppProject restrictions, ensure `database` namespace is allowed

### 7.4 Auto-Prune Risk
- Set `prune: false` for Valkey — it is stateful (PVC) and auto-prune could delete the PersistentVolumeClaim if a values.yaml change removes a resource
- `selfHeal: true` is safe — it only reverts manual changes, it does not prune Git-removed resources when prune is false

### 7.5 bitnami/valkey Image Tags
- `values.yaml` currently uses `tag: latest` for all bitnami images
- This is flagged in the values.yaml itself ("NOTE: Bitnami removed versioned tags from free Docker Hub")
- ArgoCD will not detect image tag changes as drift (it only diffs Helm-rendered manifests)
- For production stability, pin to SHA digests when ready (noted in values.yaml)

---

## 8. Recommendations

### Recommendation 1 (PRIMARY): Create ArgoCD Application Directly

**Approach**: Create an ArgoCD `Application` manifest in the Git repo at `helm/valkey/argocd-application.yaml` and apply it via `kubectl apply`. ArgoCD will then manage Valkey independently of Devtron's pipeline system.

**Why**: This is the exact use case ArgoCD's multi-source Application feature was built for. It requires zero Devtron configuration, leverages the already-configured Git PAT and bitnami repo, and provides native auto-sync on Git push.

**Steps**:
1. Verify `valkey-auth` secret exists in `database` namespace
2. Create `helm/valkey/argocd-application.yaml` with the multi-source spec (see Section 3.4)
3. Apply: `kubectl apply -f helm/valkey/argocd-application.yaml -n devtroncd`
4. Verify in ArgoCD UI: Application should appear as "Synced" / "Healthy"
5. (Optional) Configure GitHub webhook to ArgoCD for push-triggered sync

**Git push -> auto-deploy flow**:
```
Push to main
    -> ArgoCD detects change (polling 3min, or webhook <1min)
    -> helm template bitnami/valkey with updated values.yaml
    -> If rendered manifests differ from cluster state
    -> ArgoCD syncs to database namespace
    -> Valkey updated
```

### Recommendation 2 (ALTERNATIVE): Use Helm Wrapper Chart Path

**Approach**: Point ArgoCD's single source at `helm/valkey/` in the Git repo. ArgoCD handles `helm dependency update` automatically for charts with declared dependencies.

```yaml
sources:
  - repoURL: 'https://github.com/HelixStax/helix-stax-infrastructure'
    path: helm/valkey
    targetRevision: main
    helm:
      releaseName: valkey
```

**Pro**: Single source, uses existing Chart.yaml structure.
**Con**: ArgoCD must download bitnami dependency at each sync — adds latency and requires bitnami repo to be reachable. Also: the `Chart.yaml` currently says `version: "2.x.x"` which is a range, not a pin. ArgoCD requires exact version for reproducibility.

### Recommendation 3 (NOT RECOMMENDED): Chart Store with Manual Values

**Approach**: Deploy via Devtron Chart Store, paste values.yaml content into the inline editor, click Deploy manually when values change.

**Why not**: Breaks GitOps. Values.yaml in Git becomes out of sync with what is deployed. No audit trail via Git. Manual process. Defeats the purpose of the Git repo holding values.

### Recommendation 4 (NOT RECOMMENDED): Custom App with Dummy CI

**Approach**: Create a Devtron Custom App with a "Deploy Image from External Service" CI pipeline and configure it to receive a webhook trigger. Use the webhook to trigger on Git push.

**Why not**: Extremely convoluted. The "Deploy Image from External Service" webhook expects a Docker image reference payload, not a Helm values change signal. This would require a proxy/adapter service to translate Git webhooks into Devtron image webhooks. Unnecessary complexity when ArgoCD natively handles this.

---

## 9. Step-by-Step Guide: ArgoCD Multi-Source Application for Valkey

### Prerequisites
- `database` namespace exists: `kubectl get ns database`
- `valkey-auth` secret exists: `kubectl get secret valkey-auth -n database`
- ArgoCD accessible: Devtron dashboard -> ArgoCD tab, or `kubectl port-forward svc/devtroncd-argocd-server -n devtroncd 8080:443`

### Step 1: Verify bitnami repo in ArgoCD

In ArgoCD UI: Settings -> Repositories. Confirm `https://charts.bitnami.com/bitnami` is listed as a Helm repository (already configured per task context).

### Step 2: Create the ArgoCD Application manifest

Create `helix-stax-infrastructure/helm/valkey/argocd-application.yaml`:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: valkey
  namespace: devtroncd
  labels:
    app.kubernetes.io/managed-by: argocd
    team: platform
spec:
  project: default
  sources:
    - repoURL: 'https://charts.bitnami.com/bitnami'
      chart: valkey
      targetRevision: '2.2.3'          # Pin to exact version — check latest: helm search repo bitnami/valkey
      helm:
        releaseName: valkey
        valueFiles:
          - '$values/helm/valkey/values.yaml'
    - repoURL: 'https://github.com/HelixStax/helix-stax-infrastructure'
      targetRevision: main
      ref: values
  destination:
    server: https://kubernetes.default.svc
    namespace: database
  syncPolicy:
    automated:
      prune: false       # Never auto-delete resources (stateful app — PVC safety)
      selfHeal: true     # Revert manual cluster changes automatically
    syncOptions:
      - CreateNamespace=false   # database namespace must already exist
      - ServerSideApply=true    # Recommended for large Helm charts
```

### Step 3: Apply to cluster

```bash
kubectl apply -f helm/valkey/argocd-application.yaml -n devtroncd
```

Or, if Valkey is currently deployed via Chart Store and you want to adopt it:

```bash
# Add annotation to adopt existing Helm release instead of creating new one
kubectl annotate application valkey \
  argocd.argoproj.io/sync-options=Replace=true \
  -n devtroncd
kubectl apply -f helm/valkey/argocd-application.yaml -n devtroncd
```

### Step 4: Verify in ArgoCD

1. Open ArgoCD UI
2. Find `valkey` application
3. Status should show `Synced` and `Healthy`
4. Check Resources tab: Primary StatefulSet, Service, ServiceMonitor should all be present

### Step 5: Test Git-triggered deploy

1. Make a small change to `helm/valkey/values.yaml` (e.g., change a resource limit)
2. Commit and push to `main`
3. Within 3 minutes, ArgoCD will detect the change
4. Application status will show `OutOfSync` -> `Syncing` -> `Synced`
5. kubectl shows updated configuration in the `database` namespace

### Step 6 (Optional): Configure GitHub webhook for instant sync

1. Navigate to GitHub: `HelixStax/helix-stax-infrastructure` -> Settings -> Webhooks -> Add webhook
2. Payload URL: `https://<argocd-ingress-host>/api/webhook`
3. Content type: `application/json`
4. Leave Secret blank (or configure matching the ArgoCD webhook secret)
5. Events: "Just the push event"
6. After this, Git push triggers ArgoCD sync within seconds instead of 3 minutes

---

## 10. Open Questions for Architect

1. **Existing Valkey deployment**: Is Valkey currently deployed via Chart Store? If yes, will the new ArgoCD Application adopt the existing Helm release or create a conflict? Need to check `helm list -n database` and decide whether to delete the Chart Store app first or use ArgoCD adopt annotations.

2. **ArgoCD access**: Is the ArgoCD UI exposed via Traefik IngressRoute? If not, kubectl port-forward is needed for Step 4 verification.

3. **bitnami/valkey exact version**: The `Chart.yaml` says `2.x.x`. What exact version should be pinned in the Application? Run `helm search repo bitnami/valkey` to find current latest.

4. **`valkey-auth` secret**: Has this been created yet in the `database` namespace? If not, it must be created before ArgoCD sync or the Valkey pods will CrashLoopBackOff.

5. **AppProject**: Should Valkey be in the `default` ArgoCD AppProject, or does a dedicated `platform` AppProject exist or need to be created?

6. **Devtron visibility**: ArgoCD Applications created outside Devtron are not visible in Devtron's App list — they appear in ArgoCD UI only. Is this acceptable, or does the team want all workloads visible in Devtron? If Devtron visibility is required, the Chart Store + GitOps approach is the only path (accepting the values-from-UI limitation).

---

## Sources

- Devtron documentation: `https://docs.devtron.ai/docs/user-guide/` (fetched 2026-03-26)
  - `/create-application` — app creation options
  - `/deploy-chart` — Chart Store overview
  - `/deploy-chart/deployment-of-charts` — Chart Store deployment flow
  - `/creating-application/workflow` — workflow editor
  - `/creating-application/workflow/cd-pipeline` — CD pipeline config
  - `/creating-application/workflow/ci-pipeline` — CI pipeline types
  - `/app-management/configurations/gitops` — GitOps provider config
  - `/app-management/configurations/chart-repo` — chart repo registration
- ArgoCD documentation (GitHub raw): `https://raw.githubusercontent.com/argoproj/argo-cd/v2.13.0/docs/`
  - `user-guide/helm.md` — Helm chart deployment
  - `user-guide/multiple_sources.md` — multi-source Applications
- Existing codebase: `helix-stax-infrastructure/helm/valkey/` (Chart.yaml, values.yaml)
