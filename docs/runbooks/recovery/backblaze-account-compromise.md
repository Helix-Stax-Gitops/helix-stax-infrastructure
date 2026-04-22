# Recovery: Backblaze B2 Account Compromised

**Scenario**: The Backblaze B2 account — target of every backup (etcd snapshots, restic for GitLab, sealed-secrets key backups, Velero) — is under attacker control. Attackers can delete backups (destroy recovery paths), exfiltrate them (read encrypted secrets), or substitute malicious payloads.

**Severity**: P0 — Deleting backups destroys recovery paths for every other incident type.

**RTO target**: 30 minutes to lock out; 4 hours to validate backup integrity
**RPO target**: 0 for future backups; variable damage for exfiltrated past backups

---

## Symptoms

- Backblaze email: login from unknown location or password reset not initiated by you
- B2 Console → Account Settings → API keys show unfamiliar entries
- Buckets missing, renamed, or file counts unexpectedly low
- Lifecycle rules changed (shortened retention, delete markers applied)
- Billing spike (attacker downloading everything)

---

## Prerequisites

- Backblaze primary account email (admin@helixstax.com) access
- 2FA recovery codes (offline) `[NEEDS USER INPUT]: confirm location`
- Age identity (if attacker exfiltrated age-encrypted backups, the identity must still be safe for them to be useless)
- Clean device

---

## Diagnosis

1. Log in to Backblaze console from clean device.
2. Account → Security → Sessions (if available) → check active sessions.
3. Account Settings → Email History → unfamiliar login notifications.
4. App Keys → list; note any unfamiliar.
5. Buckets → confirm expected list: `helix-stax-backups`, any additional buckets.
6. For each bucket: check file count vs. expected, check lifecycle settings, check retention settings.

---

## Recovery procedure

### Phase 1 — Lock out (target: 10 minutes)

1. Change account password (32-char random).
2. Reset 2FA; enroll new TOTP or hardware key on clean device.
3. **Revoke ALL application keys** — Account → App Keys → delete every one.
4. Review allowed-for and capabilities of any key you didn't delete (there should be none left).

### Phase 2 — Assess damage (target: 1 hour)

5. For each bucket:
   - File count matches expected? If dramatically lower → files deleted
   - Check "Show file versions" and "Show unfinished large files" to find orphans / deleted versions
   - If deletes are recent and bucket has lifecycle rules with "hide delete", undelete may be possible
6. Object Lock status — if **Compliance mode** is enabled on the bucket, attackers could not have deleted objects (good news). If `Governance` or `None`, assume worst case.
7. Check Cap / bandwidth usage in last 7 days:
   - Account → Usage → Download bandwidth
   - A large spike = exfiltration occurred
8. Identify which backups were touched:
   - etcd snapshots (`etcd/`)
   - sealed-secrets backups (`sealed-secrets/`)
   - restic GitLab (`gitlab/`)
   - Velero (`velero/`)

### Phase 3 — Recover and harden (target: 3 hours)

9. Issue new application keys with minimal scope:
   - `B2_RESTORE_READONLY` — bucket-scoped, read-only, for recovery operations
   - `B2_BACKUP_WRITE` — bucket-scoped, write-only (no delete), for CronJobs
   - Store in CF Secrets Store:
     ```bash
     echo "KEY_ID" | wrangler secret put B2_ACCOUNT_ID --name secrets-vault
     echo "KEY" | wrangler secret put B2_ACCOUNT_KEY --name secrets-vault
     ```
10. Enable **Object Lock in Compliance mode** on every backup bucket (prevents future deletions, even by attackers):
    - B2 Console → bucket → Object Lock → Enable Compliance mode → set retention (e.g., 90 days)
    - Note: existing objects are not retroactively locked; only new objects get the lock
11. Update consumers of the new B2 keys:
    - etcd snapshot CronJob (apps cluster)
    - Velero backup config
    - restic GitLab CronJob
    - sealed-secrets backup CronJob
12. Restore deleted backups if possible:
    - `b2 ls --versions` to find deleted file versions
    - `b2 hide-file` reverse via re-upload from any surviving copy
    - If no copy exists: backup is lost; trigger fresh snapshot immediately
13. Verify the integrity of remaining backups:
    - etcd: `k3s etcd-snapshot ls` after downloading
    - sealed-secrets: `age --decrypt` test
    - restic: `restic check`

---

## Verification

1. Only new app keys exist; old ones all deleted.
2. Every bucket has Object Lock (Compliance) enabled on new writes.
3. Backup CronJobs on cluster have run successfully since rotation:
   ```bash
   kubectl -n kube-system get jobs | grep backup
   ```
4. Most recent snapshots validated for integrity (at least one per category).

---

## Post-recovery

- **audience::compliance** — HALT-level incident. File detailed record. Note: destruction of backups is a reportable event for SOC 2 Type II.
- Assume age-encrypted backups that were exfiltrated are safe **only if** the age identity is not also compromised. If any doubt — see [age-identity-lost.md](age-identity-lost.md) for rotation.
- Notify Backblaze support. Request audit trail of API usage in the compromise window.
- Evaluate moving to B2 + secondary (AWS S3 Glacier Deep Archive, Wasabi) for critical backups — single provider is single point of failure.
- Enforce hardware-key 2FA on Backblaze.
- Post-mortem within 72 hours.

---

## Related runbooks

- [age-identity-lost.md](age-identity-lost.md) — Rotate age identity
- [hetzner-account-compromise.md](hetzner-account-compromise.md) — Likely follow-up audit
- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — Likely follow-up audit
- [security-incident-activation.md](security-incident-activation.md) — Incident flow
