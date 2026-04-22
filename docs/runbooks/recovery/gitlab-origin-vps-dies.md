# Recovery: GitLab Origin VPS Dies

**Scenario**: The OVH VPS hosting self-hosted GitLab CE (`15.204.119.241`, `platform.helixstax.net`) is unreachable — disk failure, OVH hardware issue, accidental destroy, or OS corruption. All git repos served by this VPS are offline. ArgoCD cannot sync, no code pushes possible, CI/CD pipelines fail.

**Severity**: P0 — No code changes or deploys until restored.

**RTO target**: 2 hours (restore from restic backup) or 4 hours (fresh VPS + restore)
**RPO target**: Depends on restic schedule — typically 1 hour

---

## Symptoms

- `git push origin HEAD` → `ssh: connect to host platform.helixstax.net port 22: Connection timed out`
- `curl https://platform.helixstax.net/api/v4/version` → timeout or 502
- CF Tunnel to GitLab returns `1033` / `1034` (origin unreachable)
- OVH Control Panel shows VPS `off` or in rescue mode
- ArgoCD `argocd-repo-server` logs: `fatal: unable to access ... Connection timed out`

---

## Prerequisites

- OVH API credentials (application key, secret, consumer key) in CF Secrets Store
- `restic` installed on workstation or on a helper VM with B2 credentials
- Backblaze B2 application key with read access to `helix-stax-backups/gitlab/`
- Age identity (if backups are age-encrypted)
- `ssh-keygen` + admin key for rebuild
- Current GitLab runtime config: `docs/runbooks/gitlab-admin-settings.md` (if merged) and `opentofu/origin/`

---

## Diagnosis

1. Is the VPS actually down?
   ```bash
   ping 15.204.119.241
   ssh -o ConnectTimeout=5 ubuntu@15.204.119.241 "echo alive"
   ```
2. Check OVH Control Panel: https://www.ovh.com/manager/
   - VPS status, recent operations log, hardware alerts
3. Check CF Tunnel state:
   ```bash
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/tunnels" \
     | jq '.result[] | select(.name=="helix-apps-gitlab")'
   ```
4. Check restic backup recency:
   ```bash
   restic -r b2:helix-stax-backups:gitlab snapshots --last
   ```

---

## Recovery procedure

### Path A — VPS recoverable (rescue console)

1. Activate OVH Rescue mode from Control Panel.
2. SSH into rescue:
   ```bash
   ssh root@15.204.119.241  # rescue password emailed by OVH
   ```
3. Mount root filesystem, run `fsck`, attempt boot recovery.
4. If successful: reboot normal, follow `origin-restore-drill.md` (on `feat/origin-backups-restic-b2` branch) to validate state.
5. If filesystem corrupt → Path B.

### Path B — Rebuild on fresh VPS, restore from restic

1. Provision a new VPS via OVH Manager or API:
   - Same template (Ubuntu 24.04 LTS recommended)
   - Same or larger tier (2 vCPU, 4GB+ RAM for GitLab CE)
   - Note the new IP
2. Apply Ansible hardening + GitLab installation:
   ```bash
   cd ansible/
   ansible-playbook -i inventory/origin.yml \
     -e "origin_host=<NEW_IP>" \
     playbooks/origin-bootstrap.yml
   ```
3. Install restic on the new VPS, pull the backup:
   ```bash
   ssh ubuntu@<NEW_IP> <<'EOF'
   sudo apt install -y restic
   export B2_ACCOUNT_ID=<value>
   export B2_ACCOUNT_KEY=<value>
   export RESTIC_PASSWORD=<value>
   sudo restic -r b2:helix-stax-backups:gitlab restore latest --target /
   EOF
   ```
4. Apply GitLab config from backup:
   ```bash
   ssh ubuntu@<NEW_IP> "sudo gitlab-ctl reconfigure"
   ```
5. Start GitLab:
   ```bash
   ssh ubuntu@<NEW_IP> "sudo gitlab-ctl start"
   ```
6. Update CF Tunnel to route `platform.helixstax.net` → `<NEW_IP>:443`:
   ```bash
   # Edit tunnel config via cloudflared CLI or CF Dashboard
   # Update A record if using direct DNS fallback
   ```
7. Update DNS A record if applicable:
   ```bash
   # Via CF API or Dashboard
   ```

### Path C — No restic backup available

This means every commit history made on that GitLab server is gone. Partial recovery:
1. Re-create projects on fresh GitLab from any local clones team members have:
   ```bash
   cd /path/to/local/clone
   git remote set-url origin https://platform.helixstax.net/<new-path>
   git push --all origin
   git push --tags origin
   ```
2. Accept data loss for any repos with no local clones.
3. File an incident report — this should not happen.

---

## Verification

1. GitLab UI loads: `https://platform.helixstax.net`
2. API responds:
   ```bash
   curl https://platform.helixstax.net/api/v4/version
   ```
3. Known project lists correctly:
   ```bash
   curl -H "PRIVATE-TOKEN: $GITLAB_ROOT_PAT" \
     https://platform.helixstax.net/api/v4/projects?per_page=100 | jq '.[].path_with_namespace'
   ```
4. Push-pull cycle works from workstation:
   ```bash
   git push origin HEAD
   git pull origin main
   ```
5. ArgoCD syncs successfully:
   ```bash
   kubectl -n argocd rollout restart deployment argocd-repo-server
   argocd app sync --grpc-web all
   ```

---

## Post-recovery

- **audience::compliance** — Log in `docs/incidents/`. Calculate actual RPO (difference between backup time and incident time).
- Verify the restic backup CronJob resumes on the new VPS.
- Run a full origin-restore-drill within 14 days to validate the procedure.
- Review OVH monitoring — consider adding Uptime Robot or Grafana Synthetic Checks for the `platform.helixstax.net` endpoint.
- Update CLAUDE.md if the IP changed.
- Consider migrating to managed GitLab or hosted git (GitHub private) if OVH reliability becomes a risk.

---

## Related runbooks

- [origin-restore-drill.md](../origin-restore-drill.md) — Full restore validation (currently on `feat/origin-backups-restic-b2` branch)
- [cf-tunnel-dies.md](cf-tunnel-dies.md) — If tunnel also needs rebuild
- [gitlab-projects-deleted.md](gitlab-projects-deleted.md) — If projects are missing but VPS is up
- [all-git-history-corrupted.md](all-git-history-corrupted.md) — If history is corrupt but VPS is up
