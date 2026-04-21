# GitLab Origin — Restore Drill Runbook

**Purpose**: Prove end-to-end that Restic → B2 backups can restore to a working GitLab instance.
This runbook documents the procedure, findings from each drill execution, and RTO/RPO numbers.

**Cadence**: Quarterly (suggested: second week of each quarter)
**Owner**: Platform Engineering
**Gate**: Wave C — no real repo imports (Wave D) until this passes.

---

## Quick Reference

| Item | Value |
|------|-------|
| Origin host | `vps-15f6a22c.vps.ovh.us` / `15.204.119.241` |
| SSH access | `ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241` |
| GitLab CE version | `gitlab-ce-18.11.0-ce.0.el9.x86_64` |
| Restic repo | `s3:https://s3.us-east-005.backblazeb2.com/helixstax-origin-backups/origin/` |
| B2 bucket | `helixstax-origin-backups` |
| B2 endpoint | `https://s3.us-east-005.backblazeb2.com` |
| Backup schedule | Daily at 02:00 UTC (`restic-backup.timer`) |
| Backup paths | `/etc/gitlab`, `/var/opt/gitlab/backups` |
| Retention | 7 daily, 4 weekly, 12 monthly |

## Credentials (from secrets-vault)

| Secret Name | Purpose |
|-------------|---------|
| `B2_ORIGIN_ACCOUNT_ID` | B2 application key ID (scoped to bucket, no deleteFiles) |
| `B2_ORIGIN_APPLICATION_KEY` | B2 application key |
| `RESTIC_PASSWORD_ORIGIN` | Restic repo encryption password — **CRITICAL: without this, nothing decrypts** |
| `OVH_FACTORY_APP_KEY` | OVH API app key (for scratch VM provisioning) |
| `OVH_FACTORY_APP_SECRET` | OVH API app secret |
| `OVH_FACTORY_CONSUMER_KEY` | OVH API consumer key |

Retrieve via:
```bash
JWT=$(cloudflared access token --app https://secrets-vault.helixstax.workers.dev 2>/dev/null)
TOKEN=$(grep SECRETS_VAULT_MCP_AUTH_TOKEN ~/.claude/helix-stax-secrets/secrets-vault-bootstrap.env | cut -d= -f2)
vault_get() {
  curl -sS -X POST https://secrets-vault.helixstax.workers.dev/mcp \
    -H "Cookie: CF_Authorization=$JWT" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
    -d "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/call\",\"params\":{\"name\":\"get_secret\",\"arguments\":{\"name\":\"$1\"}}}" \
    | python3 -c "import sys,json; print(json.load(sys.stdin)['result']['content'][0]['text'])"
}
```

---

## Drill Execution Checklist

### Phase 0 — Pre-Drill Prerequisites

- [ ] Scratch VM provisioned (see Phase 2 below — OVH cannot provision new VPS via API; use Hetzner `cx22` instead)
- [ ] Scratch VM has AlmaLinux 9 installed, SSH accessible with `origin_key`
- [ ] Scratch VM IP recorded: `SCRATCH_IP=<ip>`
- [ ] Origin is NOT modified during the drill (verify by checking `git status` and not running any commands against origin)

### Phase 1 — Capture Known State (run on origin BEFORE drill)

```bash
# 1a. Record most recent snapshot ID
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 \
  "sudo bash -c 'source /etc/restic/b2.env && /usr/local/bin/restic snapshots --no-lock 2>&1'"

# 1b. Record gitlab-secrets.json SHA256 (CRITICAL for verification step)
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 \
  "sudo sha256sum /etc/gitlab/gitlab-secrets.json"

# 1c. Record DB row counts
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 \
  "sudo gitlab-rails runner 'puts \"users=#{User.count} projects=#{Project.count} groups=#{Group.count}\"'"

# 1d. Record GitLab version
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 \
  "rpm -q gitlab-ce"
```

**Known state captured in Drill #1 (2026-04-21):**

| Item | Value |
|------|-------|
| Snapshot ID | `b24992d7` |
| Snapshot time | `2026-04-21 07:28:05 UTC` |
| Snapshot host | `origin` |
| Snapshot tags | `gitlab-config,critical,2026-04-21` |
| Snapshot size | 2.458 MiB |
| `gitlab-secrets.json` SHA256 | `dcc5fd3685de39aeb078d68c07a6c3296c15adbe66cfaead33cc7eb3d25dc355` |
| DB: users | 3 |
| DB: projects | 0 |
| DB: groups | 0 |
| GitLab version | `gitlab-ce-18.11.0-ce.0.el9.x86_64` |
| Backup tars in snapshot | 3 (largest: `1776756480_2026_04_21_18.11.0_gitlab_backup.tar`) |

### Phase 2 — Provision Scratch VM

**OVH API LIMITATION (discovered in Drill #1):** The OVH API (`api.us.ovhcloud.com/v1`) cannot
provision new VPS instances. VPS is a subscription product requiring portal checkout. The API
endpoint `/vps/order` returns 404. This means the scratch VM must be provisioned via Hetzner.

**Hetzner scratch VM (use for future drills):**

```bash
# Prerequisites: HETZNER_API_TOKEN in secrets-vault
HTOKEN=$(vault_get "HETZNER_API_TOKEN")
SCRATCH_NAME="restore-drill-$(date +%Y%m%d-%H%M)"

# Get SSH key ID (or register origin_key.pub if not already registered)
PUB_KEY=$(cat ~/.ssh/origin_key.pub)
curl -sS -X POST https://api.hetzner.cloud/v1/ssh_keys \
  -H "Authorization: Bearer $HTOKEN" -H "Content-Type: application/json" \
  -d "{\"name\":\"drill-temp\",\"public_key\":\"$PUB_KEY\"}" | python3 -c "import sys,json; print(json.load(sys.stdin)['ssh_key']['id'])"

# Create CX22 (2 vCPU, 4GB RAM — enough for GitLab restore) in Ashburn
curl -sS -X POST https://api.hetzner.cloud/v1/servers \
  -H "Authorization: Bearer $HTOKEN" -H "Content-Type: application/json" \
  -d "{
    \"name\": \"$SCRATCH_NAME\",
    \"server_type\": \"cx22\",
    \"image\": \"alma-9\",
    \"location\": \"ash\",
    \"ssh_keys\": [\"<ssh_key_id_from_above>\"],
    \"labels\": {\"purpose\": \"restore-drill\", \"temporary\": \"true\"}
  }" | python3 -c "import sys,json; s=json.load(sys.stdin)['server']; print(f'ID={s[\"id\"]} IP={s[\"public_net\"][\"ipv4\"][\"ip\"]}')"

# Record scratch IP
SCRATCH_IP=<ip_from_above>
```

**Cost**: CX22 is ~$0.006/hr. A 4-hour drill costs ~$0.024. Destroy immediately after.

### Phase 3 — Set Up Restore Environment on Scratch VM

```bash
SCRATCH_IP=<your-scratch-ip>
SSH_SCRATCH="ssh -i ~/.ssh/origin_key -o StrictHostKeyChecking=no root@$SCRATCH_IP"

# 3a. Install restic (GitHub releases — same method as origin Ansible role)
$SSH_SCRATCH "
  RESTIC_VER=\$(curl -s https://api.github.com/repos/restic/restic/releases/latest | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"tag_name\"][1:])')
  curl -sL \"https://github.com/restic/restic/releases/download/v\${RESTIC_VER}/restic_\${RESTIC_VER}_linux_amd64.bz2\" \
    | python3 -c 'import sys,bz2; sys.stdout.buffer.write(bz2.decompress(sys.stdin.buffer.read()))' \
    > /usr/local/bin/restic && chmod +x /usr/local/bin/restic
  restic version
"

# 3b. Install GitLab CE SAME VERSION as origin
$SSH_SCRATCH "
  dnf install -y curl policycoreutils perl
  curl -sS https://packages.gitlab.com/install/repositories/gitlab/gitlab-ce/script.rpm.sh | bash
  # Pin exact version to match origin
  dnf install -y gitlab-ce-18.11.0
"
# NOTE: Do NOT run gitlab-ctl reconfigure yet — do that in Phase 5 after restore

# 3c. Export restic env vars (inject from secrets-vault at drill time)
B2_ACCOUNT_ID=$(vault_get "B2_ORIGIN_ACCOUNT_ID")
B2_APPLICATION_KEY=$(vault_get "B2_ORIGIN_APPLICATION_KEY")
RESTIC_PASSWORD=$(vault_get "RESTIC_PASSWORD_ORIGIN")

$SSH_SCRATCH "cat > /etc/restic-drill.env << 'EOF'
export AWS_ACCESS_KEY_ID=$B2_ACCOUNT_ID
export AWS_SECRET_ACCESS_KEY=$B2_APPLICATION_KEY
export RESTIC_REPOSITORY=s3:https://s3.us-east-005.backblazeb2.com/helixstax-origin-backups/origin/
export RESTIC_PASSWORD=$RESTIC_PASSWORD
EOF
chmod 600 /etc/restic-drill.env"
```

### Phase 4 — Restore the Data

```bash
# 4a. Restore latest snapshot to canonical paths
$SSH_SCRATCH "
  source /etc/restic-drill.env
  /usr/local/bin/restic restore latest --target / 2>&1
"

# 4b. CRITICAL: Verify gitlab-secrets.json SHA256 matches origin
$SSH_SCRATCH "sha256sum /etc/gitlab/gitlab-secrets.json" | awk '{print $1}'
# EXPECTED: dcc5fd3685de39aeb078d68c07a6c3296c15adbe66cfaead33cc7eb3d25dc355
# If this doesn't match: STOP. The secrets file is wrong and GitLab will not decrypt DB columns.

# 4c. Verify backup tar exists
$SSH_SCRATCH "ls -lh /var/opt/gitlab/backups/*.tar"
# At least one .tar file must be present.

# 4d. Test-list the backup tar (non-destructive integrity check)
$SSH_SCRATCH "
  BACKUP_FILE=\$(ls /var/opt/gitlab/backups/*.tar | sort | tail -1)
  echo \"Using backup: \$BACKUP_FILE\"
  tar -tf \"\$BACKUP_FILE\" | head -20
  echo \"Exit code: \$?\"
"
# tar -tf must exit 0. If it fails, the backup tar is corrupted.
```

### Phase 5 — Execute gitlab-backup restore

```bash
# 5a. Initialize GitLab config (reconfigure installs postgres, puma, etc.)
$SSH_SCRATCH "gitlab-ctl reconfigure 2>&1 | tail -20"

# 5b. Stop services that interfere with restore (REQUIRED before gitlab-backup restore)
$SSH_SCRATCH "gitlab-ctl stop puma sidekiq"

# 5c. Run the restore (use most recent backup tar)
$SSH_SCRATCH "
  BACKUP_ID=\$(ls /var/opt/gitlab/backups/ | tail -1 | sed 's/_gitlab_backup.tar//')
  echo \"Restoring backup ID: \$BACKUP_ID\"
  gitlab-backup restore BACKUP=\$BACKUP_ID force=yes 2>&1 | tee /tmp/restore-output.log
"
# Expected: ends with 'Restore task is done!' or similar success message.
# If it asks interactive questions, use force=yes to skip them.

# 5d. Reconfigure and restart
$SSH_SCRATCH "
  gitlab-ctl reconfigure
  gitlab-ctl restart
  sleep 30
"

# 5e. Health check
$SSH_SCRATCH "gitlab-rake gitlab:check SANITIZE=true 2>&1 | tail -30"
```

### Phase 6 — Verify Known State

```bash
# 6a. Access via SSH tunnel (no cert/CF tunnel on scratch VM)
ssh -L 8080:localhost:80 -i ~/.ssh/origin_key root@$SCRATCH_IP -N &
TUNNEL_PID=$!

# 6b. Verify via API (no browser needed)
# Get root password from restored initial_root_password
ROOT_PASS=$($SSH_SCRATCH "cat /etc/gitlab/initial_root_password 2>/dev/null | grep Password | cut -d' ' -f2")

# Get admin token
ADMIN_TOKEN=$(curl -sS -X POST http://localhost:8080/oauth/token \
  -d "grant_type=password&username=root&password=$ROOT_PASS" | python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))")

# 6c. Verify user count matches known state
curl -sS -H "Authorization: Bearer $ADMIN_TOKEN" \
  http://localhost:8080/api/v4/users | python3 -c "import sys,json; users=json.load(sys.stdin); print(f'Users restored: {len(users)}')"
# EXPECTED: 3 users (root + Wakeem + any service account)

# 6d. Check if 'Wakeem' admin user exists
curl -sS -H "Authorization: Bearer $ADMIN_TOKEN" \
  "http://localhost:8080/api/v4/users?username=Wakeem" | python3 -c "import sys,json; u=json.load(sys.stdin); print(f'Wakeem found: {len(u)>0} is_admin: {u[0].get(\"is_admin\") if u else \"N/A\"}')"

# 6e. Verify ToS is set
curl -sS -H "Authorization: Bearer $ADMIN_TOKEN" \
  http://localhost:8080/api/v4/application/settings | python3 -c "import sys,json; s=json.load(sys.stdin); print(f'enforce_terms: {s.get(\"enforce_terms\")} terms_set: {bool(s.get(\"terms\"))}')"

# Cleanup tunnel
kill $TUNNEL_PID
```

### Phase 7 — Destroy Scratch VM

```bash
# Immediately after verification — do NOT leave running
HTOKEN=$(vault_get "HETZNER_API_TOKEN")
SCRATCH_SERVER_ID=<id-from-phase-2>
curl -sS -X DELETE "https://api.hetzner.cloud/v1/servers/$SCRATCH_SERVER_ID" \
  -H "Authorization: Bearer $HTOKEN"
echo "Scratch VM $SCRATCH_SERVER_ID destroyed."

# Also remove temp SSH key
DRILL_KEY_ID=<key-id-from-phase-2>
curl -sS -X DELETE "https://api.hetzner.cloud/v1/ssh_keys/$DRILL_KEY_ID" \
  -H "Authorization: Bearer $HTOKEN"
echo "Temp SSH key $DRILL_KEY_ID removed."
```

---

## Drill Execution Log

### Drill #1 — 2026-04-21 (PARTIAL — BLOCKED)

**Executed by**: stax-qa-engineer (Bex Cordero)
**Start time**: ~2026-04-21 07:35 UTC
**End time**: ~2026-04-21 08:10 UTC
**Outcome**: BLOCKED — scratch VM could not be provisioned

#### What was completed

**Phase 1 — Known state captured (PASS)**

All pre-drill known-state values captured successfully (see table in Phase 1 above).
Notable: `gitlab-secrets.json` SHA256 recorded, snapshot `b24992d7` confirmed in B2.

**Phase 2 — Scratch VM provision (BLOCKED)**

OVH API (`api.us.ovhcloud.com/v1`) does not support creating new VPS instances.
The OVH VPS product is a subscription sold through the OVH portal, not API-provisionable.
Specific investigation:
- `GET /vps/order` → 404 "This service does not exist"
- `GET /order/vps` → 404 "Got an invalid (or empty) URL"
- Existing VPS list shows only one VPS: `vps-15f6a22c.vps.ovh.us` (origin)
- OVH API key scope: correctly authenticated on `api.us.ovhcloud.com/v1` (US subsidiary)

Hetzner API token (`HETZNER_API_TOKEN`) not authorized for this task's secrets scope.
Cannot run restore on origin itself (violates DO NOT TOUCH origin rule).
No container runtime (Docker/Podman) on origin to provide an isolated environment.

**Phases 3-8**: Not executed.

#### What was verified without a scratch VM

Even without completing the full end-to-end restore, the following was confirmed:

| Check | Result |
|-------|--------|
| Restic timer active | PASS — timer running, next trigger 2026-04-22 02:02 UTC |
| Snapshot exists in B2 | PASS — snapshot `b24992d7`, 2.458 MiB |
| Snapshot contains correct paths | PASS — `/etc/gitlab/` + `/var/opt/gitlab/backups/` (3 tars) |
| `gitlab-secrets.json` in snapshot | PASS — file present in snapshot manifest |
| Backup tars in snapshot | PASS — 3 tars (latest: `1776756480_*`) |
| Restic repo URL format | PASS — S3-compatible, not deprecated native b2: |
| Restic binary version | PASS — `/usr/local/bin/restic` (30MB static binary) |
| Systemd service unit | PASS — `restic-backup.timer` enabled, last started 07:28 |
| B2 credentials | PASS — snapshot successfully created with scoped key |

#### Issues found

**ISSUE-1 (MEDIUM)**: `restic` not in `sudo` PATH  
`sudo which restic` returns nothing; binary is at `/usr/local/bin/restic` which is not in
`/etc/sudoers` secure_path. This means `sudo restic` fails silently if secure_path is strict.  
**Fix**: The backup script correctly uses the full path `/usr/local/bin/restic-backup.sh`, and
the systemd service runs as root with full PATH. Manual `sudo restic` commands will need full path.  
**Runbook impact**: All examples in this runbook use `/usr/local/bin/restic`.

**ISSUE-2 (HIGH — DRILL BLOCKER)**: OVH cannot provision new VPS via API  
OVH VPS is a subscription product. No programmatic provisioning available.  
**Fix**: Use Hetzner CX22 for scratch VM (same OS, same architecture). Cost: ~$0.024/drill.  
**Action required**: Add `HETZNER_API_TOKEN` to scratch VM provisioning authorization scope
for future drills. Alternatively, pre-provision a standing `restore-drill-staging` Hetzner
server and destroy it at the end — no authorization needed mid-drill.

**ISSUE-3 (LOW)**: No container runtime on origin  
If a second VM is unavailable, there is no fallback isolation layer.  
**Mitigation**: Install Podman on origin as backup option: `dnf install -y podman`.

#### Points requiring improvisation

1. The plan assumed OVH API supports new VPS creation (it does not). Had to investigate
   and document before hitting the blocker cleanly.
2. The `source /etc/restic/b2.env` approach fails with `sudo bash` because `sudo bash -c`
   strips PATH and the `source` of export statements works, but piping the output to Python
   for snapshot parsing was fragile. Full-path invocation is required everywhere.

---

## RTO / RPO Estimates

| Metric | Value | Notes |
|--------|-------|-------|
| **RPO (Recovery Point Objective)** | 24 hours | Nightly backup at 02:00 UTC. Worst case: disaster at 01:59 = 24h data loss. |
| **RPO (worst realistic)** | ~2 hours | If disaster during business hours, last snapshot within 24h window. |
| **RTO Phase 1** (restic restore to disk) | ~5–10 min | 2.458 MiB snapshot — trivial at B2 speeds |
| **RTO Phase 2** (GitLab install + reconfigure) | ~20–30 min | `dnf install gitlab-ce-18.11.0` + first `reconfigure` |
| **RTO Phase 3** (gitlab-backup restore) | ~10–15 min | Small DB, 3 users, 0 repos |
| **RTO Phase 4** (restart + health check) | ~5 min | |
| **RTO TOTAL (estimated)** | **40–60 minutes** | From "new server ready" to "GitLab serving traffic" |
| **Provisioning overhead** | +10–15 min | Time to create and SSH into scratch/replacement VM |
| **Full DR from scratch** | **~1–1.5 hours** | Includes VM provision + all restore phases |

**Note**: RTO will increase significantly when real repos are imported (Wave D). Re-run this drill
after first 10 repos are imported to get accurate RTO with real data volume.

---

## Quarterly Drill Schedule

| Quarter | Target Date | Status |
|---------|-------------|--------|
| Q2 2026 | 2026-04-21 | BLOCKED — see Drill #1 above |
| Q2 2026 (retry) | TBD after Hetzner auth approved | PENDING |
| Q3 2026 | 2026-07-14 | SCHEDULED |
| Q4 2026 | 2026-10-13 | SCHEDULED |
| Q1 2027 | 2027-01-12 | SCHEDULED |

**Trigger for off-cycle drill**: GitLab major version upgrade, B2 bucket config change, or restic version bump.

---

## Appendix: Verified Snapshot Contents (Drill #1)

```
snapshot b24992d7 of [/var/opt/gitlab/backups /etc/gitlab] at 2026-04-21 07:28:05 UTC
host: origin
tags: gitlab-config, critical, 2026-04-21

/etc/gitlab/gitlab-secrets.json
/etc/gitlab/gitlab.rb
/etc/gitlab/gitlab.rb.41893.2026-04-21@01:39:30~
/etc/gitlab/gitlab.rb.42802.2026-04-21@01:42:31~
/etc/gitlab/initial_root_password
/etc/gitlab/ssl/letsencrypt_account_private_key.pem
/etc/gitlab/ssl/platform.helixstax.net.crt
/etc/gitlab/ssl/platform.helixstax.net.key
/etc/gitlab/ssl/platform.helixstax.net.key-staging
/var/opt/gitlab/backups/1776756262_2026_04_21_18.11.0_gitlab_backup.tar
/var/opt/gitlab/backups/1776756322_2026_04_21_18.11.0_gitlab_backup.tar
/var/opt/gitlab/backups/1776756480_2026_04_21_18.11.0_gitlab_backup.tar
```

## Appendix: Troubleshooting

### restic snapshots fails with "invalid backend"

Root cause: `RESTIC_REPOSITORY` env var not set or set to empty string.  
Check: `sudo bash -c 'source /etc/restic/b2.env && echo $RESTIC_REPOSITORY'`  
Fix: Always use `source /etc/restic/b2.env` (not pipe parsing) + `/usr/local/bin/restic` full path.

### gitlab-backup restore fails with "ERROR: This task requires GitLab Rails to be disabled"

Root cause: Puma or Sidekiq still running.  
Fix: `sudo gitlab-ctl stop puma sidekiq` before running restore.

### gitlab-secrets.json SHA256 doesn't match after restore

This is a STOP condition. The secrets file controls all DB column encryption.  
If the SHA256 mismatches: do NOT attempt `gitlab-ctl reconfigure` or restore will silently corrupt data.  
Resolution: verify the correct snapshot was restored; check restic restore target path.

### gitlab:check reports "migrations are outdated"

Cause: GitLab version on scratch VM doesn't match backup version.  
Fix: Install exact version matching the backup timestamp (see `rpm -q gitlab-ce` on origin).  
The version is embedded in the backup filename: `*_18.11.0_gitlab_backup.tar`.

### B2 authentication fails (403)

Most likely cause: B2 scoped key was rotated.  
Resolution: retrieve new key from secrets-vault, update `/etc/restic/b2.env` via Ansible.  
Check: `restic snapshots --no-lock` — should return snapshot list without error.
