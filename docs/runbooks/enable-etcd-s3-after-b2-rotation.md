# Enable etcd S3 Snapshots After B2 Key Rotation

**Author**: Wakeem Williams
**Date**: 2026-04-21
**Status**: READY-TO-EXECUTE
**Platform**: helix-stax-control-plane (178.156.140.176)

---

## Context

etcd snapshots to Backblaze B2 were deferred during Phase 3 bootstrap because the B2 master key was leaked in a transcript. The cluster currently takes **local-only** etcd snapshots to `/var/lib/rancher/k3s/server/db/snapshots/`.

Local snapshots are lost if the control plane disk is wiped. This runbook activates offsite S3 snapshots in approximately 5 minutes once B2 credentials are in place.

**Bucket**: `helix-stax-etcd-snapshots` (Backblaze B2, us-east-005)
**Schedule**: every 6 hours (`0 */6 * * *`)
**Retention**: 5 most-recent snapshots

---

## Prerequisites

- [ ] B2 master key has been rotated in the B2 Dashboard
- [ ] New scoped key `helix-stax-etcd-snapshots-write` has been minted (see Step 1)
- [ ] New credentials pushed to CF Secrets Store (see Step 2)
- [ ] SSH access to 178.156.140.176 port 2222 working
- [ ] `ansible-playbook` available (run from WSL if on Windows)
- [ ] `aws` CLI available locally (for verification step)

---

## Step 1: Rotate the B2 Scoped Key (B2 Dashboard)

1. Log in to [Backblaze B2 Dashboard](https://secure.backblaze.com/b2_buckets.htm)
2. Navigate to **Account → App Keys**
3. Find the old key named `helix-stax-etcd-snapshots-write` and **Delete** it
4. Click **Add a New Application Key** with these settings:

   | Field | Value |
   |-------|-------|
   | Name of Key | `helix-stax-etcd-snapshots-write` |
   | Allow access to Bucket | `helix-stax-etcd-snapshots` (specific bucket only) |
   | Type of Access | Read and Write |
   | File name prefix | *(leave blank)* |
   | Duration | *(no expiration — managed by key rotation)* |

5. Copy the **keyID** (starts with `005` or similar) — this is `B2_ETCD_ACCESS_KEY`
6. Copy the **applicationKey** (long random string) — this is `B2_ETCD_SECRET_KEY`

> The applicationKey is shown **only once**. Copy it before closing the dialog.

---

## Step 2: Push Credentials to CF Secrets Store

Push both values to the vault via the CF Workers API. The `secrets-vault.helixstax.workers.dev` Worker reads these at runtime.

### Method A — Use existing push script (if available)

```bash
# Authenticate first if JWT has expired
cloudflared access login https://secrets-vault.helixstax.workers.dev

# Push credentials (replace placeholders with real values)
bash ~/.claude/scripts/push-secret.sh B2_ETCD_ACCESS_KEY "<keyID_from_step_1>"
bash ~/.claude/scripts/push-secret.sh B2_ETCD_SECRET_KEY "<applicationKey_from_step_1>"
```

### Method B — CF API directly

```bash
# Requires CF_ACCOUNT_ID and a token with Workers Secrets write permission
CF_ACCOUNT_ID="<your-account-id>"
CF_WORKER_NAME="secrets-vault"

# Push access key
curl -X PUT \
  "https://api.cloudflare.com/client/v4/accounts/${CF_ACCOUNT_ID}/workers/scripts/${CF_WORKER_NAME}/secrets" \
  -H "Authorization: Bearer ${CLOUDFLARE_TOKEN_WORKERS}" \
  -H "Content-Type: application/json" \
  -d '{"name":"B2_ETCD_ACCESS_KEY","text":"<keyID_from_step_1>","type":"secret_text"}'

# Push secret key
curl -X PUT \
  "https://api.cloudflare.com/client/v4/accounts/${CF_ACCOUNT_ID}/workers/scripts/${CF_WORKER_NAME}/secrets" \
  -H "Authorization: Bearer ${CLOUDFLARE_TOKEN_WORKERS}" \
  -H "Content-Type: application/json" \
  -d '{"name":"B2_ETCD_SECRET_KEY","text":"<applicationKey_from_step_1>","type":"secret_text"}'
```

---

## Step 3: Run the One-Shot Enable Script

```bash
cd HelixStax/helix-stax-infrastructure

# On WSL (required — Windows ansible-playbook.exe is broken)
wsl bash -c "
  export SECRETS_VAULT_URL=https://secrets-vault.helixstax.workers.dev
  cd /mnt/c/Users/MSI\ LAPTOP/HelixStax/helix-stax-infrastructure
  bash scripts/enable-etcd-s3-snapshots.sh
"
```

**Expected output** (abbreviated):

```
[STEP]  ▶ Step 1: Fetch B2 credentials from vault
[PASS]  ✓ Credentials fetched from vault
[STEP]  ▶ Step 2: Apply etcd S3 config via Ansible
...
PLAY RECAP *****
helix-stax-control-plane : ok=12  changed=3  unreachable=0  failed=0
[PASS]  ✓ Ansible playbook completed
[STEP]  ▶ Step 3: Verify snapshot appears in B2
[PASS]  ✓ --etcd-s3 flag present in K3s process
[PASS]  ✓ Snapshot 'verify-1745276400' found in B2 bucket 'helix-stax-etcd-snapshots'
╔══════════════════════════════════════════════════════════╗
║  etcd S3 Snapshot Verification: PASS                     ║
╚══════════════════════════════════════════════════════════╝
```

---

## Step 4: Verify Manually (Optional)

```bash
# SSH to the CP node and check the running K3s process
ssh -i ~/.ssh/id_ed25519 -p 2222 wakeem@178.156.140.176 \
  "ps aux | grep '[k]3s server' | tr ' ' '\n' | grep etcd-s3"

# Expected output (should see these flags):
# --etcd-s3
# --etcd-s3-bucket=helix-stax-etcd-snapshots
# --etcd-s3-endpoint=s3.us-east-005.backblazeb2.com

# List snapshots in B2 directly
export AWS_ACCESS_KEY_ID="<B2_ETCD_ACCESS_KEY>"
export AWS_SECRET_ACCESS_KEY="<B2_ETCD_SECRET_KEY>"
aws s3 ls \
  --endpoint-url https://s3.us-east-005.backblazeb2.com \
  --region us-east-005 \
  s3://helix-stax-etcd-snapshots/
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
```

---

## Troubleshooting

| Symptom | Likely Cause | Fix |
|---------|-------------|-----|
| `B2 credentials could not be fetched from vault` | Creds not yet pushed to vault | Complete Steps 1-2 first |
| `--etcd-s3 flag NOT found in running K3s process` | K3s not restarted after config change | Re-run `enable-etcd-s3-snapshots.sh` |
| `Snapshot did NOT appear in B2 within 60s` | Wrong bucket name or insufficient key permissions | Verify bucket name and B2 key permissions |
| `AccessDenied` from aws CLI | Key missing `listBuckets` permission | Re-mint the B2 scoped key with all 4 permissions |
| `NoSuchBucket` | Bucket does not exist or wrong region | Verify `helix-stax-etcd-snapshots` exists in B2 region us-east-005 |
| Ansible: `UNREACHABLE` | SSH connectivity | Confirm SSH access: `ssh -i ~/.ssh/id_ed25519 -p 2222 wakeem@178.156.140.176` |
| K3s fails to restart | etcd-s3 drop-in has bad syntax | Check drop-in: `systemctl status k3s` + `journalctl -u k3s -n 50` |

---

## Ongoing Monitoring

Once enabled, snapshots run automatically at `0 */6 * * *` UTC. To confirm a recent
snapshot exists:

```bash
# Check for a snapshot in the last 7 hours (6h schedule + 1h buffer)
export AWS_ACCESS_KEY_ID="$(bash ~/.claude/scripts/fetch-secret.sh B2_ETCD_ACCESS_KEY)"
export AWS_SECRET_ACCESS_KEY="$(bash ~/.claude/scripts/fetch-secret.sh B2_ETCD_SECRET_KEY)"

CUTOFF=$(date -u -d '7 hours ago' '+%Y-%m-%d %H:%M' 2>/dev/null || \
         date -u -v-7H '+%Y-%m-%d %H:%M')  # macOS fallback

aws s3 ls \
  --endpoint-url https://s3.us-east-005.backblazeb2.com \
  --region us-east-005 \
  s3://helix-stax-etcd-snapshots/ | \
  awk -v cutoff="${CUTOFF}" '$0 >= cutoff' | \
  grep -q "snap-" && echo "SNAPSHOT_RECENT: OK" || echo "SNAPSHOT_RECENT: STALE"

unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
```

Add this check to `docs/runbooks/control-plane-health.md` monitoring checklist
(file to be created in a separate task covering full CP health runbook).

---

## Related Files

| File | Purpose |
|------|---------|
| `scripts/enable-etcd-s3-snapshots.sh` | One-shot flip-on orchestrator |
| `scripts/verify-etcd-s3-snapshots.sh` | Verification (triggers manual snapshot + polls B2) |
| `ansible/playbooks/k3s-enable-etcd-s3.yml` | Ansible playbook (configures K3s systemd drop-in) |
| `ansible/roles/k3s_server/defaults/main.yml` | Role defaults (bucket name, endpoint, region) |
