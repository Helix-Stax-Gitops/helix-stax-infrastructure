# Recovery: Age Identity Lost

**Scenario**: The age identity key used to decrypt sealed-secrets backups is lost, corrupted, or inaccessible. The encrypted backup tarballs at `b2://helix-stax-backups/sealed-secrets/` cannot be decrypted without it. If the in-cluster sealing key is also lost, all SealedSecret resources become permanently unrecoverable plaintext-less.

**Severity**: P0 — Backups are worthless without the key. Full secret reprovisioning required.

**RTO target**: 4 hours (reprovision) to 24 hours (if client secrets involved)
**RPO target**: Not applicable — data itself is not lost, only the key to decrypt backups

---

## Symptoms

- `age --decrypt -i age-key.txt backup.tar.gz.age` returns `no identity matched any of the recipients`
- `age-key.txt` file is missing, zero bytes, or unreadable
- Scheduled `backup-sealed-secrets-key.sh` alerts stopped arriving
- Restore drill (quarterly) fails during decrypt step

---

## Prerequisites

- CF Secrets Store access (`secrets-vault.helixstax.workers.dev`) — look for `AGE_IDENTITY_BACKUP` or similar
- Yubikey or offline paper backup of age identity (if maintained — `[NEEDS USER INPUT]`: confirm offline copy location)
- Write access to Sealed Secrets namespace in apps cluster
- `kubectl` context for apps cluster
- Backblaze B2 credentials (read-only minimum) to retrieve the backup tarballs

---

## Diagnosis

1. Check if the in-cluster sealing key still works:
   ```bash
   kubectl -n kube-system get secret -l sealedsecrets.bitnami.com/sealed-secrets-key -o name
   ```
   - Output: at least one `sealed-secrets-key-*` — **good**, cluster can still decrypt existing SealedSecrets
   - No output — see [sealed-secrets-sealing-key-lost.md](sealed-secrets-sealing-key-lost.md) **(compound disaster)**

2. Check if age identity exists in any known location:
   - `~/.config/helix-stax/age-key.txt` (workstation)
   - CF Secrets Store: `AGE_IDENTITY_BACKUP` or `SEALED_SECRETS_AGE_IDENTITY`
   - Yubikey slot (if configured)
   - Paper/offline backup `[NEEDS USER INPUT]: location`

3. Check most recent encrypted backup:
   ```bash
   b2 ls b2://helix-stax-backups/sealed-secrets/ | tail -5
   ```

---

## Recovery procedure

### Path A — Sealing key IS in cluster (most likely case)

You do NOT need the encrypted backup. The cluster can re-seal any secret you have plaintext access to. The age identity was for disaster recovery only. Regenerate it.

1. Generate a new age identity:
   ```bash
   age-keygen -o age-key-new.txt
   ```
2. Store the new identity in CF Secrets Store:
   ```bash
   wrangler secret put AGE_IDENTITY --name secrets-vault < age-key-new.txt
   ```
3. Capture the public recipient (starts with `age1...`) — you'll need it next.
4. Update the backup CronJob to encrypt future backups to the new recipient:
   - Edit `helm/sealed-secrets/values.yaml` → `backup.ageRecipient`
   - Helm upgrade: `helm upgrade sealed-secrets ./helm/sealed-secrets -n kube-system`
5. Force an immediate backup run:
   ```bash
   kubectl -n kube-system create job --from=cronjob/sealed-secrets-backup manual-$(date +%s)
   ```
6. Verify the new backup decrypts with the new identity (see Verification below).
7. Document the old encrypted backups as undecryptable — rotate them out after 90 days.

### Path B — Sealing key also lost (P0 compound)

Stop here. Jump to [sealed-secrets-sealing-key-lost.md](sealed-secrets-sealing-key-lost.md). All SealedSecret resources must be re-created from plaintext sources, and every credential must be rotated.

---

## Verification

1. New identity decrypts latest backup:
   ```bash
   age --decrypt -i age-key-new.txt /tmp/latest-backup.tar.gz.age | tar -tz | head
   ```
2. CronJob ran successfully:
   ```bash
   kubectl -n kube-system get jobs -l app=sealed-secrets-backup --sort-by=.metadata.creationTimestamp | tail
   ```
3. Alert pipeline still firing on failure — force a failure test by rotating the B2 token and confirming the alert, then restoring the token.

---

## Post-recovery

- **audience::compliance** — Log the identity rotation in `docs/runbooks/credential-rotation-log.md` with date, reason, old fingerprint, new fingerprint.
- Rotate all credentials that were considered compromised only if the old age identity was known to be exposed (not just lost).
- Update the quarterly DR drill to validate both the age identity AND the in-cluster sealing key.
- Consider shamir-splitting the new age identity across 3 offline locations (Yubikey + paper + password manager) to prevent recurrence.

---

## Related runbooks

- [sealed-secrets-key-backup.md](../sealed-secrets-key-backup.md) — How backups are generated
- [sealed-secrets-key-fingerprint.md](../sealed-secrets-key-fingerprint.md) — How to verify the in-cluster key
- [sealed-secrets-sealing-key-lost.md](sealed-secrets-sealing-key-lost.md) — Compound disaster path
- [credential-rotation-log.md](../credential-rotation-log.md) — Rotation audit trail
