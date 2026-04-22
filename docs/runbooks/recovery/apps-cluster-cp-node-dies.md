# Recovery: Apps Cluster Control Plane Node Dies

**Scenario**: The `heart` control plane node (Hetzner cpx31, `178.156.233.12`) is gone — Hetzner hardware failure, disk corruption, OS filesystem destroyed, or accidental destroy. The k3s API server is unreachable, workers are orphaned, no kubectl commands succeed.

**Severity**: P0 — Entire apps cluster is down. Every internal service unreachable.

**RTO target**: 2 hours (etcd restore from B2) or 4 hours (provision fresh + restore)
**RPO target**: 5 minutes (etcd snapshot interval) to 1 hour (last B2 upload)

---

## Symptoms

- `kubectl get nodes` hangs or returns `connection refused` to `178.156.233.12:6443`
- Hetzner console shows node in `off`, `destroyed`, or rescue mode
- Cloudflare Tunnel (`helix-apps`) logs show all routes failing upstream
- `ping 178.156.233.12` fails consistently

---

## Prerequisites

- `HCLOUD_TOKEN` with `server:write` scope
- Ansible vault password and `ansible/` playbooks on workstation
- Most recent etcd snapshot in B2: `b2://helix-stax-backups/etcd/`
- Age identity to decrypt sealed-secrets key backup (if full rebuild required)
- SSH admin key and current admin CIDR in Hetzner Firewall

---

## Diagnosis

1. Is the node actually dead or a network blip?
   ```bash
   # From a different network (mobile hotspot, cloud shell)
   ping 178.156.233.12
   ssh -p 2222 wakeem@178.156.233.12 "echo alive"
   ```
2. Hetzner Cloud Console → Servers → `helix-stax-cp` → status
   - `running` + unreachable → networking issue, try Rescue Console
   - `off` → attempt start; if fails, hardware problem
   - `destroyed` → full rebuild required
3. Check etcd backup recency:
   ```bash
   b2 ls b2://helix-stax-backups/etcd/ | tail -5
   ```

---

## Recovery procedure

### Path A — Node accessible via Rescue Console

1. Boot into Hetzner Rescue (Dashboard → server → Rescue → Activate).
2. Reboot node into rescue.
3. Mount the root disk, check filesystem:
   ```bash
   fsck /dev/sda1
   mount /dev/sda1 /mnt
   ```
4. Inspect `/mnt/var/lib/rancher/k3s/server/db/` — is etcd data intact?
5. If filesystem is recoverable: unmount, reboot normally, re-run Ansible `control-plane-health` playbook.
6. If corrupted: continue to Path B.

### Path B — Full rebuild from etcd snapshot

1. Provision a replacement cpx31 in Hetzner (same IP target if possible):
   ```bash
   cd opentofu/apps-cluster/
   tofu apply -target=module.control_plane -var="recreate_cp=true"
   ```
   - The IP will likely change; capture the new one.
2. Run Ansible hardening and k3s install WITHOUT cluster init:
   ```bash
   cd ansible/
   ansible-playbook -i inventory/apps-cluster.yml \
     -e "control_plane_init=false" \
     playbooks/apps-cluster-bootstrap.yml
   ```
3. Download the latest etcd snapshot:
   ```bash
   ssh -p 2222 wakeem@<NEW_CP_IP> "sudo mkdir -p /var/lib/rancher/k3s/server/db/snapshots/"
   b2 download-file-by-name helix-stax-backups etcd/latest.db /tmp/etcd-snapshot.db
   scp -P 2222 /tmp/etcd-snapshot.db wakeem@<NEW_CP_IP>:/tmp/
   ssh -p 2222 wakeem@<NEW_CP_IP> "sudo mv /tmp/etcd-snapshot.db /var/lib/rancher/k3s/server/db/snapshots/"
   ```
4. Restart k3s in cluster-restore mode:
   ```bash
   ssh -p 2222 wakeem@<NEW_CP_IP> <<'EOF'
   sudo systemctl stop k3s
   sudo k3s server \
     --cluster-reset \
     --cluster-reset-restore-path=/var/lib/rancher/k3s/server/db/snapshots/etcd-snapshot.db
   # Wait for "Managed etcd cluster bootstrapped"
   sudo systemctl start k3s
   EOF
   ```
5. Update DNS if IP changed:
   ```bash
   # Update A records: helixstax.net, *.helixstax.net, platform.helixstax.net
   # Use the cf-admin-token-based script (or manually via dashboard)
   ```
6. Re-join workers to the new CP (they will re-register automatically within 2 minutes if the CP IP is stable; otherwise SSH each worker and update `/etc/systemd/system/k3s-agent.service.env`).

### Path C — No etcd snapshot available (disaster)

1. Rebuild from scratch via `opentofu apply` + Ansible + fresh k3s cluster.
2. Re-apply all Helm charts via ArgoCD:
   ```bash
   kubectl apply -f k8s/bootstrap/00-namespaces.yaml
   kubectl apply -f k8s/bootstrap/01-networkpolicies-default-deny.yaml
   # Bootstrap sealed-secrets (see sealed-secrets-sealing-key-lost.md if key also lost)
   # Bootstrap ArgoCD, point at git
   ```
3. Data restore per workload (see workload-tier runbooks: CNPG, MongoDB, MinIO).

---

## Verification

1. `kubectl get nodes` shows CP + all workers `Ready`.
2. `kubectl get pods -A | grep -vE "Running|Completed"` is empty or only CrashLoopBackOff pods with known causes.
3. Every internal service URL returns expected content:
   ```bash
   for url in https://grafana.helixstax.net/api/health https://argocd.helixstax.net/api/version; do
     curl -s -o /dev/null -w "%{http_code} $url\n" "$url"
   done
   ```
4. ArgoCD shows all apps `Synced` + `Healthy`.

---

## Post-recovery

- **audience::compliance** — Log the recovery in `docs/incidents/`. Include: time to detect, time to restore, data loss window.
- Confirm etcd snapshot CronJob is running and uploading to B2 (check last modified timestamp).
- If IP changed, update all documentation (CLAUDE.md, Ansible inventory, admin CIDR docs).
- Schedule post-mortem within 72 hours to identify root cause (hardware, operator error, attack).
- Consider adding a hot standby CP (k3s HA mode with 3 CP nodes) if RTO/RPO targets are too loose.

---

## Related runbooks

- [apps-cluster-etcd-corrupted.md](apps-cluster-etcd-corrupted.md) — CP alive, etcd data wrong
- [cf-dns-misconfiguration.md](cf-dns-misconfiguration.md) — If DNS updates needed
- [admin-lockout-recovery.md](../infra/admin-lockout-recovery.md) — If Hetzner firewall blocks you
- [enable-etcd-s3-after-b2-rotation.md](../enable-etcd-s3-after-b2-rotation.md) — Etcd S3 backup setup
