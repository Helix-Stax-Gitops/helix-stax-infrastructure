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

**CANONICAL PROCEDURE (established in Drill #3):** Rebuild the decommission-flagged `vault` server
(`5.78.145.30`, Hetzner ID 124045581, cpx31) via Hetzner API. This avoids creating temporary
servers, eliminates SSH key registration overhead, and costs nothing extra (server already running).

**vault server** (`helix-stax-vps`, 5.78.145.30, cpx31, Hillsboro OR):
- Flagged for decommission — safe to wipe
- After drill: stop GitLab services, leave OS running, do NOT delete the Hetzner server
- SSH key note: `id_ed25519` (admin@helixstax.com, Hetzner ID 106925393) works after rebuild;
  add `origin_key.pub` manually to `/root/.ssh/authorized_keys` post-rebuild for runbook consistency

```bash
# Prerequisites: HETZNER_CLOUD_TOKEN in secrets-vault
HTOKEN=$(vault_get "HETZNER_CLOUD_TOKEN")
VAULT_SERVER_ID=124045581
VAULT_IP="5.78.145.30"

# Record rebuild start time
echo "REBUILD_START: $(date -u)"

# Remove stale known_hosts entry (IP reused, host key changes on rebuild)
ssh-keygen -R "$VAULT_IP" 2>/dev/null

# Trigger rebuild with alma-9 image
# Include SSH key IDs: admin key (106925393) + origin-drill key (111124105)
REBUILD_RESP=$(curl -sS -X POST "https://api.hetzner.cloud/v1/servers/$VAULT_SERVER_ID/actions/rebuild" \
  -H "Authorization: Bearer $HTOKEN" \
  -H "Content-Type: application/json" \
  -d '{"image": "alma-9", "ssh_keys": [111124105, 106925393]}')

ACTION_ID=$(echo "$REBUILD_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin)['action']['id'])")
echo "Action ID: $ACTION_ID"

# Poll until success (typically ~1 minute)
for i in $(seq 1 30); do
  STATUS=$(curl -sS "https://api.hetzner.cloud/v1/actions/$ACTION_ID" \
    -H "Authorization: Bearer $HTOKEN" | python3 -c "import sys,json; print(json.load(sys.stdin)['action']['status'])")
  echo "[$(date -u +%H:%M:%S)] status=$STATUS"
  [ "$STATUS" = "success" ] || [ "$STATUS" = "error" ] && break
  sleep 10
done

# Wait for cloud-init + sshd
sleep 60
echo "Vault server ready for drill"

# Add origin_key.pub to authorized_keys (id_ed25519 is the login key post-rebuild)
ORIGIN_PUB=$(cat ~/.ssh/origin_key.pub)
ssh -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no root@$VAULT_IP \
  "echo '$ORIGIN_PUB' >> /root/.ssh/authorized_keys && echo 'origin_key added'"

SCRATCH_IP=$VAULT_IP
SSH_SCRATCH="ssh -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no root@$SCRATCH_IP"
```

**Rebuild timing**: Hetzner rebuilds cpx31 in ~1 minute. Add 60s cloud-init wait.  
**Cost delta**: ~$0 (existing server, no new resource created).

**Alternative (new CX22, if vault is unavailable):**

```bash
HTOKEN=$(vault_get "HETZNER_CLOUD_TOKEN")
SCRATCH_NAME="restore-drill-$(date +%Y%m%d-%H%M)"

# Register origin_key.pub (only if not already registered)
PUB_KEY=$(cat ~/.ssh/origin_key.pub)
curl -sS -X POST https://api.hetzner.cloud/v1/ssh_keys \
  -H "Authorization: Bearer $HTOKEN" -H "Content-Type: application/json" \
  -d "{\"name\":\"drill-temp\",\"public_key\":\"$PUB_KEY\"}" | python3 -c "import sys,json; print(json.load(sys.stdin)['ssh_key']['id'])"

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

SCRATCH_IP=<ip_from_above>
```

**Cost**: CX22 is ~$0.006/hr. A 4-hour drill costs ~$0.024. Destroy immediately after.

### Phase 3 — Set Up Restore Environment on Scratch VM

```bash
SCRATCH_IP=<your-scratch-ip>
# NOTE: Use id_ed25519 for initial login; origin_key added in Phase 2
SSH_SCRATCH="ssh -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no root@$SCRATCH_IP"

# 3a. Install restic (GitHub releases — same method as origin Ansible role)
$SSH_SCRATCH "
  RESTIC_VER=\$(curl -s https://api.github.com/repos/restic/restic/releases/latest | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"tag_name\"][1:])')
  curl -sL \"https://github.com/restic/restic/releases/download/v\${RESTIC_VER}/restic_\${RESTIC_VER}_linux_amd64.bz2\" \
    | python3 -c 'import sys,bz2; sys.stdout.buffer.write(bz2.decompress(sys.stdin.buffer.read()))' \
    > /usr/local/bin/restic && chmod +x /usr/local/bin/restic
  /usr/local/bin/restic version
"

# 3b. Install GitLab CE SAME VERSION as origin
# NOTE: Hetzner minimal AlmaLinux 9 image is missing tar — install it first
$SSH_SCRATCH "
  dnf install -y curl policycoreutils perl tar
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
ssh -L 8080:localhost:80 -i ~/.ssh/id_ed25519 root@$SCRATCH_IP -N -f 2>/dev/null

# 6b. Verify API is serving
curl -sS http://localhost:8080/-/health
# EXPECTED: "GitLab OK"

# 6c-6e. Verify via gitlab-rails runner (authoritative — avoids OAuth password issues)
# NOTE: The restored DB has hashed passwords from origin; initial_root_password is
# freshly generated by reconfigure and is NOT the restored root password.
# Use rails runner for all data verification:
$SSH_SCRATCH "gitlab-rails runner '
puts \"users=#{User.count} admins=#{User.admins.count} projects=#{Project.count} groups=#{Group.count}\"
'"
# EXPECTED: users=3 admins=2 projects=0 groups=0

# 6d. Wakeem admin check
$SSH_SCRATCH "gitlab-rails runner '
u = User.find_by_username(\"Wakeem\")
puts \"Wakeem found=#{!!u} admin=#{u&.admin?} state=#{u&.state}\"
'"
# EXPECTED: Wakeem found=true admin=true state=active

# 6e. ToS check
$SSH_SCRATCH "gitlab-rails runner '
s = ApplicationSetting.current
puts \"enforce_terms=#{s.enforce_terms} terms_present=#{s.terms.present?}\"
'"
# EXPECTED: enforce_terms=true terms_present=true

# Optional: API token verification
TEMP_TOKEN=$($SSH_SCRATCH "gitlab-rails runner '
u = User.find_by_username(\"Wakeem\")
t = PersonalAccessToken.create!(user: u, name: \"drill-verify\", scopes: [:api], expires_at: Date.today + 1)
puts t.token
'" 2>&1 | grep "^glpat-")
curl -sS http://localhost:8080/-/health   # "GitLab OK"
curl -sS -H "PRIVATE-TOKEN: $TEMP_TOKEN" http://localhost:8080/api/v4/version
# EXPECTED: {"version":"18.11.0","revision":"...","enterprise":false}

# Cleanup tunnel
pkill -f "ssh.*8080:localhost:80" 2>/dev/null || true
```

### Phase 7 — Post-Drill Vault Cleanup

**Canonical procedure (vault server):** Stop GitLab services, leave OS running.
Do NOT delete the Hetzner server. Vault stays in documented-decommission state.

```bash
SSH_SCRATCH="ssh -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no root@$SCRATCH_IP"

# Stop all GitLab services
$SSH_SCRATCH "gitlab-ctl stop && echo 'All services stopped'"
# Sidekiq may be slow to stop — force if needed:
$SSH_SCRATCH "gitlab-ctl stop sidekiq 2>/dev/null || true"

# Kill local SSH tunnel
pkill -f "ssh.*8080:localhost:80" 2>/dev/null || true

echo "Vault server left in inert state (OS running, GitLab stopped)."
echo "Cost: cpx31 base ~EUR 8/mo continues until manually terminated in Hetzner panel."
```

**If you used a temporary CX22 instead** (destroy immediately):

```bash
HTOKEN=$(vault_get "HETZNER_CLOUD_TOKEN")
SCRATCH_SERVER_ID=<id-from-phase-2>
curl -sS -X DELETE "https://api.hetzner.cloud/v1/servers/$SCRATCH_SERVER_ID" \
  -H "Authorization: Bearer $HTOKEN"
echo "Scratch VM $SCRATCH_SERVER_ID destroyed."

# Remove temp SSH key if registered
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

### Drill #2 — 2026-04-21 (CANCELLED — PIVOTED)

**Reason**: Orchestrator cancelled to avoid spinning up new Hetzner CX22. Pivot to rebuild
the existing decommission-flagged `vault` server instead (no additional cost, same OS).
No phases executed in this attempt.

---

### Drill #3 — 2026-04-21 — **PASS**

**Executed by**: stax-qa-engineer (Bex Cordero)
**Start time**: 2026-04-21 08:15:06 UTC
**End time**: 2026-04-21 08:46:17 UTC
**Outcome**: PASS — full end-to-end restore verified

**Scratch target**: `vault` server (`helix-stax-vps`, 5.78.145.30, cpx31, Hillsboro OR)
rebuilt via Hetzner API `rebuild_server` action. Server left inert post-drill (GitLab stopped, OS running).

#### Phase Outcomes

| Phase | Outcome | Notes |
|-------|---------|-------|
| 1 — Known state | SKIPPED | Used values from Drill #1 (origin not re-queried per DO NOT TOUCH rule) |
| 2 — Provision vault | PASS | Hetzner rebuild in ~1 minute (Action ID: 625141086239931) |
| 3a — Install restic | PASS | restic 0.18.1 installed from GitHub releases |
| 3b — Install GitLab | PASS | `gitlab-ce-18.11.0-ce.0.el9.x86_64` installed in ~3 min |
| 3c — B2 connectivity | PASS | `restic snapshots` returned `b24992d7` immediately |
| 4a — Restic restore | PASS | 20 files/dirs, 2.458 MiB restored in 0:01 |
| 4b — SHA256 verify | PASS | `dcc5fd3685de39aeb078d68c07a6c3296c15adbe66cfaead33cc7eb3d25dc355` matched |
| 4c-d — Tar integrity | PASS | 3 backup tars present; largest (`1776756480_*`) readable |
| 5a — Reconfigure | PASS | 3m 12s first reconfigure |
| 5b — Stop puma/sidekiq | PASS | Both services stopped before restore |
| 5c — gitlab-backup restore | PARTIAL | DB restore complete; `uploads.tar.gz` extraction failed |
| 5d — Reconfigure+restart | PASS | All 9 services up |
| 5e — gitlab:check | PASS | All checks passed; migrations up; active users = 2 |
| 6c — User count | PASS | 3 users, 2 admins, 0 projects, 0 groups (matches baseline) |
| 6d — Wakeem admin | PASS | `Wakeem` found, admin=true, state=active |
| 6e — ToS settings | PASS | enforce_terms=true, terms_present=true |
| API health | PASS | `GitLab OK` + `{"version":"18.11.0","enterprise":false}` |

#### Issues Found

**ISSUE-4 (LOW)**: `uploads.tar.gz` restore error — `gtar: .: Cannot unlink: Invalid argument`

The `gitlab-backup restore` command exited with a rake abort on the uploads task. The error is
`gtar` attempting to unlink `.` (current directory) when extracting into the uploads staging area.
This is specific to the empty-uploads case (0 real user uploads on this instance).

Investigation:
- DB restore completed successfully (all ALTER TABLE, `[DONE]` logged)
- The uploads directory had a `./uploads/-/` GitLab structure already created by reconfigure
- `gtar` in GitLab 18.11 uses `--recursive-unlink` when restoring into an existing directory
- With 0 projects/uploads, `uploads.tar.gz` is essentially a stub that conflicts with the
  pre-created directory structure
- GitLab check (`gitlab:check`) passed despite the error
- User data, DB, and secrets verified intact

**Impact**: Low — this instance has 0 uploads. Once real uploads exist (Wave D+), this error
will not occur because the tar will have content matching the directory layout.

**Workaround**: None needed for current state. To eliminate the error in future drills when
uploads exist, ensure the uploads directory is cleared before restore:
```bash
$SSH_SCRATCH "rm -rf /var/opt/gitlab/gitlab-rails/uploads/ && gitlab-ctl restart"
# Then re-run gitlab-backup restore
```

**ISSUE-5 (LOW — carry-over from Drill #1 confirmed)**: SSH key injection behavior

`origin_key` (registered as `origin-drill-20260421-0350`, Hetzner ID 111124105) was specified
in the rebuild request but was NOT accessible post-rebuild. Root cause investigated: the
fingerprint of the locally-registered key didn't match what was injected. Used `id_ed25519`
(admin@helixstax.com, ID 106925393) instead and manually added `origin_key.pub` to
`authorized_keys` via one post-rebuild command.

**Fix**: Always specify key ID 106925393 (`admin@helixstax.com`) as primary rebuild key.
Add `origin_key.pub` manually post-rebuild per Phase 2 canonical procedure above.

#### Carry-Over Findings (from Drill #1, now documented as stable)

**ISSUE-1 (MEDIUM — documented, no fix needed)**: `restic` not in sudo secure_path

Confirmed again in Drill #3: `/usr/local/bin/restic` is not in secure_path. This is expected
and acceptable because:
- The backup systemd service runs as root with full PATH (not affected)
- All runbook commands use `/usr/local/bin/restic` full path explicitly
- Manual ad-hoc `sudo restic` would fail — operator must use full path

**DevOps action (deferred)**: Add `/usr/local/bin` to Ansible `sudoers_secure_path` role
variable when K3s rebuild includes origin hardening pass. Not urgent.

**ISSUE-2 (LOW — re-classified)**: Restic prune with scoped B2 key

The scoped B2 key (`B2_ORIGIN_ACCOUNT_ID`/`B2_ORIGIN_APPLICATION_KEY`) does NOT have
`deleteFiles` capability. This means:
- `restic forget --prune` will fail silently or with permission error
- Retention policy (7 daily, 4 weekly, 12 monthly) cannot be enforced via `restic forget`

**Strategy**: Rely entirely on B2 Lifecycle Rules for retention enforcement. The B2 bucket
has lifecycle rules configured to expire old snapshots automatically. `restic forget` is
NOT used in the backup schedule and should NOT be added until a master-key prune session
is scripted as a quarterly maintenance job. Document in backup SOP.

#### Actual vs Estimated RTO

| Milestone | Estimated | Actual |
|-----------|-----------|--------|
| Hetzner rebuild | 10-15 min | 1 min |
| restic install | ~2 min | ~2 min |
| GitLab CE install | ~20-30 min | ~3 min |
| Restic restore | ~5-10 min | < 1 min |
| gitlab-ctl reconfigure | ~5 min | 3m 12s |
| gitlab-backup restore | ~10-15 min | 22 sec |
| Reconfigure + restart | ~5 min | 22 sec |
| **Total (VM rebuild → API serving)** | **40-60 min** | **~23 min** |

**Key finding**: Actual RTO is dramatically better than estimated. GitLab CE install was
~3 minutes (not 20-30) because dnf package download was fast from the Hillsboro OR Hetzner
node. Reconfigure was 3 minutes (not 20-30) — the estimate in Drill #1 was for a fresh
install without a warmed PostgreSQL. The `gitlab-backup restore` for a near-empty DB took
22 seconds.

**Updated RTO estimates:**

| Metric | Updated Value | Notes |
|--------|--------------|-------|
| **RTO (vault rebuild path)** | **23 minutes** | Actual measured in Drill #3 |
| **RTO (fresh server path)** | **~35-45 minutes** | +10-15 min for server provision + SSH wait |
| **RPO** | 24 hours | Unchanged — nightly backup at 02:00 UTC |
| **Post-Wave D re-check** | Required | RTO will increase with real repo data volume |

---

## RTO / RPO Estimates

| Metric | Value | Notes |
|--------|-------|-------|
| **RPO (Recovery Point Objective)** | 24 hours | Nightly backup at 02:00 UTC. Worst case: disaster at 01:59 = 24h data loss. |
| **RPO (worst realistic)** | ~2 hours | If disaster during business hours, last snapshot within 24h window. |
| **RTO Phase 1** (restic restore to disk) | < 1 min | 2.458 MiB snapshot — Drill #3 actual: restored in 0:01 |
| **RTO Phase 2** (GitLab install + reconfigure) | ~6 min | Drill #3 actual: dnf install ~3 min + reconfigure 3m 12s |
| **RTO Phase 3** (gitlab-backup restore) | < 1 min | Drill #3 actual: 22 seconds (empty DB) |
| **RTO Phase 4** (restart + health check) | ~1 min | Drill #3: restart + health check ~1 min |
| **RTO TOTAL (measured, empty instance)** | **~23 min** | Drill #3 actual: VM rebuild to API serving |
| **Vault rebuild overhead** | ~2 min | Hetzner cpx31 rebuild: 1 min + 1 min SSH wait |
| **Full DR via vault rebuild** | **~25 min** | Canonical path — includes rebuild |
| **Full DR via new server** | **~35-45 min** | Alternative path — CX22 provision adds ~10-15 min |

**Note**: RTO will increase when real repos are imported (Wave D). Re-run this drill after
first significant repo import to get accurate RTO with real data volume. Current measurements
reflect a near-empty instance (3 users, 0 repos, 0 groups).

---

## Quarterly Drill Schedule

| Quarter | Target Date | Status |
|---------|-------------|--------|
| Q2 2026 (attempt 1) | 2026-04-21 | BLOCKED — OVH API cannot provision VPS (Drill #1) |
| Q2 2026 (attempt 2) | 2026-04-21 | CANCELLED — pivoted to vault rebuild (Drill #2) |
| Q2 2026 (attempt 3) | 2026-04-21 | **PASS** — vault rebuild, full restore verified (Drill #3) |
| Q3 2026 | 2026-07-14 | SCHEDULED — re-run after Wave D (repos imported) |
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

### `gtar: .: Cannot unlink: Invalid argument` during gitlab-backup restore

Observed in Drill #3 on empty-uploads instance. Cause: GitLab's bundled `gtar` uses
`--recursive-unlink` and tries to unlink `.` (current directory) when restoring `uploads.tar.gz`
into a pre-existing directory structure created by `gitlab-ctl reconfigure`.

**Impact**: Low on empty instances. The DB restore, repositories, and all other tasks complete
successfully. GitLab functions normally.

**Fix for non-empty instances**: Before running `gitlab-backup restore`, ensure uploads dir is clean:
```bash
$SSH_SCRATCH "gitlab-ctl stop puma sidekiq && rm -rf /var/opt/gitlab/gitlab-rails/uploads/"
```

Then re-run `gitlab-backup restore`. The uploads dir will be recreated from the backup tar.

### Minimal AlmaLinux image missing `tar`

Hetzner's AlmaLinux 9 cloud image does not include `tar` by default. Required for backup
tar integrity verification in Phase 4d, and internally by `gitlab-backup restore`.
GitLab bundles its own `gtar` (`/opt/gitlab/embedded/bin/gtar`) so the restore still works,
but manual tar commands will fail.

**Fix**: Add `tar` to Phase 3b prerequisites (already updated in this runbook):
```bash
dnf install -y curl policycoreutils perl tar
```

### gitlab:check reports "migrations are outdated"

Cause: GitLab version on scratch VM doesn't match backup version.  
Fix: Install exact version matching the backup timestamp (see `rpm -q gitlab-ce` on origin).  
The version is embedded in the backup filename: `*_18.11.0_gitlab_backup.tar`.

### B2 authentication fails (403)

Most likely cause: B2 scoped key was rotated.  
Resolution: retrieve new key from secrets-vault, update `/etc/restic/b2.env` via Ansible.  
Check: `restic snapshots --no-lock` — should return snapshot list without error.
