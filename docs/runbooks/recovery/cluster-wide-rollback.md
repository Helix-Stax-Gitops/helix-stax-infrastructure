# Recovery: Cluster-Wide Rollback

**Scenario**: A deploy went wrong at the platform level — ArgoCD synced a bad commit affecting multiple services, a Helm chart upgrade broke shared infra (Traefik, CNPG operator, sealed-secrets), or a mass config change (NetworkPolicy, RBAC, admission policies) cascaded into failures.

**Severity**: P0 if multi-service outage; P1 if degraded.

**RTO target**: 30 minutes
**RPO target**: 0 (git is authoritative; revert is idempotent)

---

## Symptoms

- Multiple ArgoCD apps simultaneously OutOfSync or Unhealthy
- Pods in CrashLoopBackOff across unrelated namespaces
- `kubectl get events -A` shows a burst of failures starting at a specific timestamp
- A recent commit touched shared infra (CRDs, admission policies, base Helm charts)
- Traefik returns 503 across all routes
- NetworkPolicy blocking previously-allowed traffic

---

## Prerequisites

- `git` access to the infrastructure repo
- `GITLAB_ROOT_PAT` or push access to origin
- kubectl admin on apps cluster
- ArgoCD CLI access (optional but useful)
- Last-known-good commit SHA (check ArgoCD history or git log before the bad deploy)

---

## Diagnosis

1. Identify the bad commit:
   ```bash
   cd helix-stax-infrastructure/
   git log --oneline -10
   # Correlate timestamps with the symptom start
   ```
2. Confirm which ArgoCD apps are affected:
   ```bash
   argocd app list --grpc-web | grep -v Healthy
   ```
3. Check recent Helm releases:
   ```bash
   helm list -A | grep -vE "deployed.*deployed"
   ```
4. Check recent admission policy changes:
   ```bash
   kubectl get validatingwebhookconfigurations
   kubectl get mutatingwebhookconfigurations
   ```

---

## Recovery procedure

### Path A — Git revert (preferred for git-managed changes)

1. Revert the bad commit:
   ```bash
   git revert --no-edit <BAD_SHA>
   git push origin main
   ```
2. Wait for ArgoCD to sync (auto-sync enabled) or force:
   ```bash
   argocd app sync -l argocd.argoproj.io/instance=platform --grpc-web
   ```
3. Monitor:
   ```bash
   argocd app list --grpc-web | grep -v Healthy
   kubectl get events -A --sort-by='.lastTimestamp' | tail -20
   ```

### Path B — Helm rollback (for Helm-managed resources deployed outside ArgoCD)

1. Find the bad release:
   ```bash
   helm history <release> -n <namespace>
   ```
2. Roll back to the prior revision:
   ```bash
   helm rollback <release> <prior-revision> -n <namespace>
   ```
3. Verify:
   ```bash
   helm list -n <namespace>
   kubectl -n <namespace> rollout status deployment/<name>
   ```

### Path C — Kubectl-level rollback (if deploy was not via git / Helm)

1. For deployments:
   ```bash
   kubectl -n <ns> rollout undo deployment/<name>
   ```
2. For ClusterRoles / NetworkPolicies / CRDs: restore from git:
   ```bash
   git checkout <GOOD_SHA> -- path/to/manifest.yaml
   kubectl apply -f path/to/manifest.yaml
   ```

### Path D — Disable admission webhooks (if webhook itself is the problem)

Admission webhook breakage causes cluster-wide apply failures:
```bash
# Temporarily disable Kyverno / sealed-secrets / other webhooks
kubectl patch validatingwebhookconfiguration <name> --type=json -p='[{"op": "replace", "path": "/webhooks/0/failurePolicy", "value": "Ignore"}]'
# Fix the underlying config
# Re-enable failurePolicy: Fail
```

### Path E — ArgoCD sync-window or auto-sync disable (halt before fix)

If the bad commit keeps auto-syncing before you can revert:
```bash
argocd app set <bad-app> --sync-policy none --grpc-web
# Fix the git repo, then re-enable:
argocd app set <bad-app> --sync-policy automated --grpc-web
```

---

## Verification

1. All ArgoCD apps `Synced` + `Healthy`:
   ```bash
   argocd app list --grpc-web | grep -cv Healthy
   # Expected: 0
   ```
2. All pods running (no CrashLoopBackOff):
   ```bash
   kubectl get pods -A | grep -vE "Running|Completed|[0-9]+/[0-9]+"
   ```
3. Traefik responsive:
   ```bash
   for host in grafana.helixstax.net argocd.helixstax.net; do
     curl -s -o /dev/null -w "%{http_code} $host\n" https://$host/healthz
   done
   ```
4. Synthetic test from Uptime Robot / Grafana Synthetic Checks returns green.

---

## Post-recovery

- **audience::compliance** — Log the incident: what commit, what broke, time to detect, time to recover.
- Post-mortem: why did this commit pass pre-merge checks?
  - Missing helm template dry-run?
  - Missing `kubectl apply --dry-run=server`?
  - Missing staging environment?
- Add safeguards:
  - Protected-branch rules require CI to pass on `main`
  - ArgoCD sync-waves to order critical infra before app deploys
  - Canary deploy pattern for shared-infra Helm charts
- If revert is insufficient and you need to restore state to an earlier cluster snapshot → see [apps-cluster-etcd-corrupted.md](apps-cluster-etcd-corrupted.md).

---

## Related runbooks

- [apps-cluster-etcd-corrupted.md](apps-cluster-etcd-corrupted.md) — If etcd-level rollback needed
- [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) — If cluster itself is broken
- [cnpg-data-loss-pitr.md](cnpg-data-loss-pitr.md), [mongodb-data-loss.md](mongodb-data-loss.md) — For data-layer rollbacks
