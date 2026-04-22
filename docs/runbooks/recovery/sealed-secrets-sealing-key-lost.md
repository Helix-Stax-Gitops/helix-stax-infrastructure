# Recovery: Sealed Secrets Sealing Key Lost In Cluster

**Scenario**: The sealed-secrets controller's in-cluster sealing key is gone (namespace wiped, secret deleted, cluster rebuilt without restoring the key). Existing `SealedSecret` resources in git cannot be decrypted by the controller. Any secret committed to git is now permanently unreadable by the platform until re-sealed with a new key.

**Severity**: P0 — Every credential the platform uses to run must be re-sealed. Expect ~2-4 hours of manual work per 10 secrets.

**RTO target**: 4 hours for platform-critical secrets, 24 hours for full re-seal
**RPO target**: 0 — no data loss if plaintext sources are available

---

## Symptoms

- Sealed-secrets controller pod log: `no key could decrypt secret`
- SealedSecret resources stuck in `SealedSecret status: no such key`
- `kubectl -n kube-system get secret -l sealedsecrets.bitnami.com/sealed-secrets-key` returns nothing
- Fresh pods can't start because referenced Secrets don't exist

---

## Prerequisites

- Age-encrypted backup of the sealing key at `b2://helix-stax-backups/sealed-secrets/` — **check this FIRST**
- Age identity to decrypt the backup (see [age-identity-lost.md](age-identity-lost.md) if also gone)
- kubectl admin access to apps cluster
- `kubeseal` CLI installed locally
- All plaintext source material for every sealed secret (vault entries, env files, team docs)

---

## Diagnosis

1. Is the key actually gone?
   ```bash
   kubectl -n kube-system get secret -l sealedsecrets.bitnami.com/sealed-secrets-key
   kubectl -n kube-system get secret -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml | grep fingerprint
   ```
2. Is there a backup?
   ```bash
   b2 ls b2://helix-stax-backups/sealed-secrets/ | tail
   ```
3. Can the backup be decrypted?
   ```bash
   age --decrypt -i age-key.txt sealed-secrets-backup-YYYY-MM-DD.tar.gz.age | tar -tz
   ```

---

## Recovery procedure

### Path A — Restore from age-encrypted backup (preferred)

1. Download the most recent backup:
   ```bash
   b2 download-file-by-name helix-stax-backups sealed-secrets/$(b2 ls helix-stax-backups/sealed-secrets/ | tail -1) /tmp/ssb.tar.gz.age
   ```
2. Decrypt:
   ```bash
   age --decrypt -i age-key.txt /tmp/ssb.tar.gz.age > /tmp/ssb.tar.gz
   tar -xzf /tmp/ssb.tar.gz -C /tmp/ssb/
   ```
3. Inspect the secret — confirm it is a Sealed Secrets key (type `kubernetes.io/tls`, label `sealedsecrets.bitnami.com/sealed-secrets-key=active`):
   ```bash
   cat /tmp/ssb/sealed-secrets-key.yaml | head -20
   ```
4. Apply to cluster:
   ```bash
   kubectl apply -f /tmp/ssb/sealed-secrets-key.yaml
   kubectl -n kube-system rollout restart deployment sealed-secrets-controller
   ```
5. Verify the controller picked up the key:
   ```bash
   kubectl -n kube-system logs deployment/sealed-secrets-controller | grep "Starting HTTP server"
   ```
6. Force re-reconcile of SealedSecrets:
   ```bash
   kubectl get sealedsecrets -A -o name | xargs -I {} kubectl annotate {} reconcile=now --overwrite
   ```

### Path B — No usable backup (compound disaster)

All SealedSecrets must be recreated. This is painful but not impossible.

1. Generate a new sealing key by deploying a fresh sealed-secrets controller:
   ```bash
   helm upgrade --install sealed-secrets ./helm/sealed-secrets -n kube-system
   ```
2. For each secret in your source of truth (CF Secrets Store, team password manager, env files), re-seal:
   ```bash
   kubectl create secret generic my-secret --from-literal=key=value --dry-run=client -o yaml \
     | kubeseal -o yaml > helm/path/to/sealed-secret.yaml
   ```
3. Commit the updated SealedSecret YAMLs:
   ```bash
   git add helm/**/sealed-secret*.yaml
   git commit -m "fix(security): re-seal all secrets after key loss"
   git push
   ```
4. Trigger ArgoCD sync to apply the new SealedSecrets.
5. Delete any stale SealedSecrets that are no longer needed.
6. Backfill the credential rotation log — treat every credential as "rotated on this date" for audit purposes.

---

## Verification

1. Zero SealedSecrets in error state:
   ```bash
   kubectl get sealedsecrets -A -o json | jq '.items[] | select(.status.conditions[]?.status=="False") | .metadata.name'
   ```
2. All downstream Secrets materialized:
   ```bash
   kubectl get secrets -A | grep -v "kubernetes.io/service-account"
   ```
3. Critical pods running:
   ```bash
   kubectl get pods -A | grep -vE "Running|Completed"
   ```
4. Force a fresh backup and verify it decrypts:
   ```bash
   kubectl -n kube-system create job --from=cronjob/sealed-secrets-backup verify-$(date +%s)
   ```

---

## Post-recovery

- **audience::compliance** — Log every re-sealed secret in `credential-rotation-log.md`. Treat Path B as a mass rotation event; every credential that was materialized from SealedSecrets must be considered rotated.
- Rotate secrets that were potentially exposed through restored backups (if the backup itself was leaked, Path A still compromises keys).
- Run a full DR drill within 7 days to validate the procedure end-to-end.
- Review why the original key was lost — was it namespace deletion, cluster rebuild, operator error? Add safeguards.

---

## Related runbooks

- [age-identity-lost.md](age-identity-lost.md) — If age identity also missing
- [sealed-secrets-key-backup.md](../sealed-secrets-key-backup.md) — Backup procedure
- [credential-rotation-log.md](../credential-rotation-log.md) — Log format
- [cluster-wide-rollback.md](cluster-wide-rollback.md) — If recovery requires full platform restart
