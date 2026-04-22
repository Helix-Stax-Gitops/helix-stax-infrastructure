---
template: runbook
category: operational
classification: internal
---

# Control-Plane Health Check Runbook

**Cluster**: helix-stax-control-plane (178.156.140.176)
**Scope**: 7 platform namespaces only — see list below.
**Last verified**: 2026-04-22T02:25Z (bootstrap day health check)

---

## Quick-Access Commands

```bash
# SSH into control plane
ssh -i ~/.ssh/id_ed25519 -p 2222 wakeem@178.156.140.176

# All kubectl commands on the node use:
sudo /usr/local/bin/k3s kubectl ...

# Or locally with kubeconfig:
export KUBECONFIG=~/.kube/helix-apps.yaml
kubectl ...
```

---

## 1. Node Health

```bash
sudo /usr/local/bin/k3s kubectl get nodes -o wide
```

**Expected output**:
```
NAME                       STATUS   ROLES                       AGE   VERSION        INTERNAL-IP       ...
helix-stax-control-plane   Ready    control-plane,etcd,master   ...   v1.32.3+k3s1   178.156.140.176   ...
```

**Failure modes**:
- `NotReady` — check `kubectl describe node helix-stax-control-plane` for pressure conditions
- `SchedulingDisabled` — check if node was cordoned with `kubectl uncordon helix-stax-control-plane`

---

## 2. All Pods Status

```bash
sudo /usr/local/bin/k3s kubectl get pods -A -o wide
```

**Expected**: All pods in `Running` or `Completed` state. No `CrashLoopBackOff`, no `Pending`.

**Filter to problems only**:
```bash
sudo /usr/local/bin/k3s kubectl get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded
```

Expected output: `No resources found` (or only Completed jobs).

---

## 3. Control-Plane Namespaces (7 services)

Run this block to check all 7 platform namespaces at once:

```bash
for ns in platform-sealed-secrets platform-cert-manager platform-cloudflared \
          platform-kong-edge platform-kong-gateway platform-argocd platform-kyverno; do
  echo "=== $ns ==="
  sudo /usr/local/bin/k3s kubectl -n $ns get pods,svc
done
```

### Expected per namespace

| Namespace | Expected pods | Notes |
|-----------|---------------|-------|
| `platform-sealed-secrets` | `sealed-secrets-*` — 1/1 Running | Controller for SealedSecret decryption |
| `platform-cert-manager` | `cert-manager-*`, `cert-manager-cainjector-*`, `cert-manager-webhook-*` — all 1/1 | TLS certificate automation |
| `platform-cloudflared` | 2/2 pods 1/1 Running (Deployment replicas=2) | Tunnel connectivity. See note on 3rd pod below. |
| `platform-kong-edge` | `kong-edge-kong-*` — 1/1 Running | External-facing Kong proxy |
| `platform-kong-gateway` | `kong-gateway-kong-*` — 1/1 Running | Internal gateway Kong proxy |
| `platform-argocd` | 6 pods (controller, applicationset, dex, redis, repo-server, server) — all 1/1 | GitOps engine |
| `platform-kyverno` | 4 pods (admission-controller, background-controller, cleanup-controller, reports-controller) — all 1/1 | Policy enforcement |

**Known issue (2026-04-22)**: A 3rd `cloudflared` pod (`cloudflared-774456d7d7-jgm8p`) is
in `CrashLoopBackOff`. This is a **stale ReplicaSet pod** from a Deployment rollout. The
new ReplicaSet (`774456d7d7`) has 3 desired replicas but only 2 seats because the old
ReplicaSet (`6d4b75b6c7`) pod is still running. The failing pod cannot establish a QUIC
connection to Cloudflare's edge — the 2 healthy pods carry all tunnel connections.

First-line diagnostic for cloudflared crash:
```bash
sudo /usr/local/bin/k3s kubectl -n platform-cloudflared logs <crashing-pod-name> --previous 2>&1 | tail -20
# Look for: "failed to dial to edge with quic" or token/credential errors
```

---

## 4. cert-manager ClusterIssuer Ready

```bash
sudo /usr/local/bin/k3s kubectl get clusterissuer -o wide
```

**Expected**:
```
NAME                READY   STATUS   AGE
selfsigned-issuer   True             ...
```

Failure: `READY=False` — check `kubectl describe clusterissuer selfsigned-issuer` for conditions.

---

## 5. cloudflared Tunnel Connectivity

```bash
sudo /usr/local/bin/k3s kubectl -n platform-cloudflared logs deploy/cloudflared --tail=30 \
  | grep -iE 'connection registered|tunnel up|error|warn' | tail -10
```

**Healthy signs**: `INF Starting tunnel tunnelID=9ddb756e-...` and subsequent
`INF connection registered` lines.

**Warning**: QUIC `WRN Connection terminated` lines are normal transient reconnections.
Only escalate if ALL connections are failing simultaneously.

Check the public endpoint end-to-end (expect 302 CF Access gate, NOT 502/530):
```bash
curl -sI --max-time 15 https://argocd.helixstax.net | head -3
# Expected first line: HTTP/1.1 302 Found (CF Access gate = tunnel is alive)
```

---

## 6. Kyverno Policies Active

```bash
sudo /usr/local/bin/k3s kubectl get clusterpolicy -o wide
```

**Expected (bootstrap minimum)**:
```
NAME                       ADMISSION   BACKGROUND   READY   AGE   FAILURE POLICY
disallow-host-namespaces   true        true         True    ...
require-resource-limits    true        true         True    ...
```

**Note (2026-04-22)**: No `disallow-latest-tag` policy is currently deployed.
The `require-resource-limits` and `disallow-host-namespaces` policies are the
only active ClusterPolicies. A `disallow-latest-tag` policy should be added as
part of the platform hardening backlog.

Failure: `READY=False` — check Kyverno admission controller logs:
```bash
sudo /usr/local/bin/k3s kubectl -n platform-kyverno \
  logs -l app.kubernetes.io/component=admission-controller --tail=20
```

---

## 7. etcd Health

### API server liveness

```bash
sudo /usr/local/bin/k3s kubectl get --raw='/healthz/etcd'
# Expected: ok

sudo /usr/local/bin/k3s kubectl get --raw='/readyz'
# Expected: last line "readyz check passed"
```

### Local snapshots

```bash
sudo ls -la /var/lib/rancher/k3s/server/db/snapshots/
```

**Expected**: At least 1 snapshot file. K3s creates local snapshots every 12 hours (0:00 and 12:00 UTC by default).

**State on 2026-04-22**: 1 snapshot (`etcd-snapshot-helix-stax-control-plane-1776816000`,
2.4MB, created 2026-04-22T00:00Z). S3/B2 snapshot upload is disabled pending
etcd master-key rotation (cluster-specific config gate). This is a known blocker —
see Open Issues below.

---

## 8. Resource Usage

```bash
sudo /usr/local/bin/k3s kubectl top nodes 2>&1 || echo "metrics-server starting — retry in 30s"
sudo /usr/local/bin/k3s kubectl top pods -A --sort-by=memory 2>&1 | head -20
```

---

## 9. Recent Events (Red Flags)

```bash
sudo /usr/local/bin/k3s kubectl get events -A --sort-by='.lastTimestamp' | tail -30
```

Filter to warnings only:
```bash
sudo /usr/local/bin/k3s kubectl get events -A --field-selector=type=Warning \
  --sort-by='.lastTimestamp' | tail -20
```

---

## 10. Sealed Secrets Key Identity Check

Verify the active sealing key fingerprint matches the record in
`docs/runbooks/sealed-secrets-key-fingerprint.md`:

```bash
sudo /usr/local/bin/k3s kubectl -n platform-sealed-secrets get secret \
  -l sealedsecrets.bitnami.com/sealed-secrets-key=active \
  -o jsonpath='{.items[0].data.tls\.crt}' \
  | base64 -d \
  | openssl x509 -fingerprint -sha256 -noout
```

**Expected fingerprint** (verified 2026-04-22):
```
sha256 Fingerprint=5C:23:B0:4E:50:BD:41:FA:C5:2D:03:DD:D0:97:A5:03:C0:25:0D:23:81:84:06:B7:1B:05:D6:B7:AA:1E:59:4B
```

If fingerprint differs → the key was rotated. Update the fingerprint record and verify
all backup locations contain the new key. Do NOT re-encrypt SealedSecrets with the old key.

Full backup and restore procedure: see `docs/runbooks/sealed-secrets-key-backup.md`.

---

## Smoke Tests

### Smoke Test 1 — Kong accepts traffic (no 5xx, no connection refused)

Run from **within the cluster** (SSH to CP node first):

```bash
sudo /usr/local/bin/k3s kubectl -n platform-kong-edge port-forward svc/kong-edge-kong-proxy 18000:80 &
sleep 2
curl -sI http://localhost:18000/
# Expected: HTTP/1.1 404 Not Found (no routes configured) — NOT 5xx or connection refused
kill %1
```

### Smoke Test 2 — cloudflared end-to-end via public URL

Run from any internet-connected machine:

```bash
curl -sI --max-time 15 https://argocd.helixstax.net | head -3
# Expected: HTTP/1.1 302 Found (CF Access gate)
# If 502 or 530: tunnel is broken — check cloudflared pod logs
```

### Smoke Test 3 — Kyverno policy enforcement (disallow-host-namespaces)

```bash
cat <<EOF | sudo /usr/local/bin/k3s kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: kyverno-policy-test
  namespace: default
spec:
  hostNetwork: true
  containers:
  - name: test
    image: alpine:3.19
    command: ["sleep", "1"]
EOF
# Expected: REJECTED by "disallow-host-namespaces" policy
# If created: Kyverno admission webhook is not enforcing

sudo /usr/local/bin/k3s kubectl delete pod kyverno-policy-test -n default --ignore-not-found
```

---

## Open Issues (as of 2026-04-22)

| Issue | Severity | Detail |
|-------|----------|--------|
| etcd S3/B2 snapshot upload disabled | MEDIUM | Pending cluster etcd master-key rotation. Only local snapshots currently created (1 snapshot as of 2026-04-22T00:00Z). User action required in K3s config. |
| cloudflared 3rd replica CrashLoopBackOff | LOW | Stale ReplicaSet pod from Deployment rollout. Tunnel traffic is served by 2 healthy pods. GC when convenient via `kubectl -n platform-cloudflared rollout restart deploy/cloudflared`. |
| Local sealed secrets backup unencrypted | HIGH | `~/.stax-sealed-secrets-backup/sealed-secrets-key-apps-20260422T012524Z.yaml` is plaintext YAML. Encrypt with age/gpg immediately. See `sealed-secrets-key-fingerprint.md` for procedure. |
| No disallow-latest-tag Kyverno policy | MEDIUM | Pods with `:latest` tag are currently admitted. Add policy to platform hardening backlog. |
