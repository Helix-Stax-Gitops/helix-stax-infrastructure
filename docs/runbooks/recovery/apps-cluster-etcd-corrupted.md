# Recovery: Apps Cluster Etcd Corrupted

**Scenario**: The k3s cluster is up (CP node reachable, API responds), but etcd data is inconsistent, some resources missing, or queries return stale / corrupted output. Symptoms: `kubectl get` returns unexpected values, controller manager emits `Invalid object` errors, operator CRDs show impossible states.

**Severity**: P1 — Cluster responds, but acting on corrupt state risks making it worse.

**RTO target**: 1 hour
**RPO target**: 5 minutes (etcd snapshot interval)

---

## Symptoms

- `kubectl get` sometimes returns stale data for 10+ seconds after update
- `etcdctl endpoint status` shows `db size` growing unbounded, or `leader changes` non-zero
- K3s server logs: `etcdserver: read-only range request timed out`, `wal: sync duration of X seconds`
- ArgoCD shows apps as `OutOfSync` that should be synced, or stuck in `Progressing` forever
- `kubectl get events -A | grep -i etcd` shows FailedGetResourceMetric or similar

---

## Prerequisites

- SSH to control plane node
- `etcdctl` installed on workstation (or use `k3s etcd-snapshot` on node)
- B2 credentials for snapshot download
- kubectl admin access (if API still responds)
- **Before starting**: `kubectl get events -A > /tmp/events-before.txt` — preserve state

---

## Diagnosis

1. Check etcd health on CP node:
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 <<'EOF'
   sudo k3s etcd-snapshot ls
   sudo journalctl -u k3s --since "1 hour ago" | grep -i etcd | tail -20
   EOF
   ```
2. Check etcd DB size (unbounded growth = defrag needed):
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 "sudo ls -lh /var/lib/rancher/k3s/server/db/etcd/member/snap/db"
   ```
3. Run an etcd consistency check:
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 "sudo ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
     --cacert=/var/lib/rancher/k3s/server/tls/etcd/server-ca.crt \
     --cert=/var/lib/rancher/k3s/server/tls/etcd/client.crt \
     --key=/var/lib/rancher/k3s/server/tls/etcd/client.key \
     endpoint status --write-out=table"
   ```

---

## Recovery procedure

### Path A — Defragment (if DB size grew, data is intact)

1. Trigger etcd defrag:
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 <<'EOF'
   sudo ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
     --cacert=/var/lib/rancher/k3s/server/tls/etcd/server-ca.crt \
     --cert=/var/lib/rancher/k3s/server/tls/etcd/client.crt \
     --key=/var/lib/rancher/k3s/server/tls/etcd/client.key \
     defrag
   EOF
   ```
2. Verify DB size shrank and API is responsive:
   ```bash
   kubectl get nodes
   kubectl get pods -A | head -20
   ```
3. If this resolves the issue, stop here. Otherwise continue to Path B.

### Path B — Restore from snapshot (data actually corrupt)

This destroys current etcd state. All changes since the snapshot are lost.

1. Pick a snapshot:
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 "sudo k3s etcd-snapshot ls"
   # Most recent on-disk snapshot; or download from B2:
   b2 ls b2://helix-stax-backups/etcd/ | tail -5
   ```
2. Stop k3s:
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 "sudo systemctl stop k3s"
   ```
3. Restore from snapshot (from the CP node):
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 <<'EOF'
   sudo k3s server \
     --cluster-reset \
     --cluster-reset-restore-path=/var/lib/rancher/k3s/server/db/snapshots/<SNAPSHOT_NAME>
   # Wait for "Managed etcd cluster bootstrapped"
   EOF
   ```
4. Restart k3s normally:
   ```bash
   ssh -p 2222 wakeem@178.156.233.12 "sudo systemctl start k3s"
   ```
5. Workers re-join within 2 minutes. Verify:
   ```bash
   kubectl get nodes
   ```
6. Re-apply any changes made after the snapshot (ArgoCD handles this automatically for git-tracked resources; manual kubectl changes are lost).

### Path C — Multiple CP nodes, one etcd member corrupt

If using HA (not current state, `[NEEDS USER INPUT]: future`), remove the bad member and re-add:
```bash
# Example; reference https://docs.k3s.io/cli/etcd-snapshot when applicable
```

---

## Verification

1. `kubectl get pods -A` returns consistent results across 3 consecutive runs.
2. ArgoCD applications reach `Synced` + `Healthy` within 10 minutes.
3. Event log is clean:
   ```bash
   kubectl get events -A | grep -iE "failed|error" | head
   ```
4. Compare `kubectl get` counts to pre-incident expectations (did we lose anything?):
   ```bash
   kubectl get pods -A | wc -l
   kubectl get sealedsecrets -A | wc -l
   ```

---

## Post-recovery

- **audience::compliance** — Log the incident in `docs/incidents/`. Capture: snapshot used, data loss window, root cause hypothesis.
- Review etcd snapshot schedule — if 5-minute interval isn't meeting RPO, move to S3-backed etcd snapshots (see [enable-etcd-s3-after-b2-rotation.md](../enable-etcd-s3-after-b2-rotation.md)).
- If corruption was caused by disk I/O pressure, check CP node disk health.
- Restart ArgoCD controller to force full reconcile:
  ```bash
  kubectl -n argocd rollout restart deployment argocd-application-controller
  ```

---

## Related runbooks

- [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) — If CP is unreachable entirely
- [enable-etcd-s3-after-b2-rotation.md](../enable-etcd-s3-after-b2-rotation.md) — Upgrade backup target
- [cluster-wide-rollback.md](cluster-wide-rollback.md) — If corruption came from a bad deploy
