# Recovery: MinIO Data Loss

**Scenario**: MinIO object storage on the apps cluster has lost data — bucket deleted, objects purged (lifecycle rule misconfiguration), disk failure in the MinIO StatefulSet, or PVC lost. MinIO hosts backup targets for CNPG, MongoDB, Velero, and user uploads. This is a second-order disaster — losing MinIO kneecaps every other restore procedure.

**Severity**: P0 if backup data lost (blocks recovery for other systems); P1 if only user-data buckets

**RTO target**: 2 hours (restore from B2) to 8 hours (full MinIO rebuild)
**RPO target**: Last B2 replication tick (typically 15 minutes)

---

## Symptoms

- `kubectl -n minio get pods` shows pods in CrashLoopBackOff or Pending
- MinIO console returns 500 or "no such bucket"
- Velero / CNPG / Mongo backup CronJobs fail with `NoSuchBucket` or `AccessDenied`
- MinIO logs: `disk not found`, `storage class unhealthy`

---

## Prerequisites

- MinIO access key + secret (CF Secrets Store: `MINIO_ROOT_USER`, `MINIO_ROOT_PASSWORD`)
- Backblaze B2 credentials (for restoring bucket contents that were replicated)
- `mc` (MinIO client) installed or available via a helper pod
- List of expected buckets (documented in `docs/architecture/minio-buckets.md` — `[NEEDS USER INPUT]: confirm doc exists`)

---

## Diagnosis

1. MinIO pod status:
   ```bash
   kubectl -n minio get pods
   kubectl -n minio describe pod minio-0
   ```
2. PVC status:
   ```bash
   kubectl -n minio get pvc
   ```
3. Bucket inventory:
   ```bash
   # From a helper pod or port-forward:
   mc alias set local http://minio.minio:9000 $MINIO_ROOT_USER $MINIO_ROOT_PASSWORD
   mc ls local
   ```
4. Check B2 replication state — is there a mirror?
   ```bash
   b2 ls b2://helix-stax-minio-mirror/ | head  # if mirror exists
   ```

---

## Recovery procedure

### Path A — Single bucket deleted, B2 mirror exists

1. Recreate the bucket in MinIO:
   ```bash
   mc mb local/<bucket-name>
   ```
2. Sync from B2 mirror:
   ```bash
   mc alias set b2 https://s3.us-west-004.backblazeb2.com $B2_ACCOUNT_ID $B2_ACCOUNT_KEY
   mc mirror b2/helix-stax-minio-mirror/<bucket-name>/ local/<bucket-name>/ --overwrite
   ```
3. Re-apply bucket policy if needed:
   ```bash
   mc anonymous set-json /path/to/policy.json local/<bucket-name>
   ```

### Path B — PVC lost on single MinIO node

If running distributed MinIO (4+ drives), self-heal kicks in once the node is restored.

1. Delete the failing pod so the StatefulSet recreates it:
   ```bash
   kubectl -n minio delete pod minio-<n>
   ```
2. Watch it come back:
   ```bash
   kubectl -n minio get pods -w
   ```
3. MinIO will rebuild the lost drive from the other replicas. Monitor:
   ```bash
   mc admin info local
   mc admin heal -r local
   ```

### Path C — Entire MinIO StatefulSet lost

1. Ensure PVCs are retained (check reclaim policy):
   ```bash
   kubectl get storageclass <sc-name> -o jsonpath='{.reclaimPolicy}'
   ```
2. If PVCs still exist: re-deploy MinIO via Helm; it will re-attach:
   ```bash
   helm upgrade --install minio ./helm/minio -n minio
   ```
3. If PVCs also lost: full rebuild from B2 mirror required (Path D).

### Path D — Full rebuild from B2

1. Re-deploy MinIO with fresh storage:
   ```bash
   helm upgrade --install minio ./helm/minio -n minio
   ```
2. Wait for MinIO to be Ready:
   ```bash
   kubectl -n minio rollout status statefulset minio
   ```
3. Create each expected bucket:
   ```bash
   for bucket in cnpg-backups mongo-backups velero rocketchat-uploads; do
     mc mb local/$bucket
   done
   ```
4. Mirror each bucket from B2:
   ```bash
   for bucket in cnpg-backups mongo-backups velero rocketchat-uploads; do
     mc mirror b2/helix-stax-minio-mirror/$bucket/ local/$bucket/ --overwrite
   done
   ```
5. Update any lifecycle rules, replication settings, and policies from source-of-truth config:
   ```bash
   kubectl apply -f k8s/minio/lifecycle-rules.yaml  # if exists
   ```

---

## Verification

1. All expected buckets exist:
   ```bash
   mc ls local | sort
   ```
2. Object counts per bucket match pre-incident expectations (compare against Grafana metric or prior `mc du` output):
   ```bash
   mc du local/cnpg-backups
   mc du local/velero
   ```
3. Downstream consumers succeed:
   ```bash
   # Trigger a test CNPG backup
   kubectl -n cnpg-system create job --from=scheduledbackup/<name> test-$(date +%s)
   # Check it succeeded
   kubectl -n cnpg-system get backup -l cnpg.io/scheduled-backup
   ```

---

## Post-recovery

- **audience::compliance** — Log the incident. If backup buckets lost, note that ALL downstream restore RTO/RPO were elevated during the outage.
- Verify B2 mirror is still running (this was your saviour):
  ```bash
  # Check the mirror CronJob / Worker / whatever mechanism is used
  ```
- Consider stricter MinIO configuration:
  - Minimum 4-drive distributed setup (survives 1-drive loss)
  - Object Lock on backup buckets (prevents accidental delete)
  - Bucket versioning enabled
- Review lifecycle rules — were aggressive delete policies the cause?
- Schedule a MinIO restore drill within 30 days.

---

## Related runbooks

- [cnpg-data-loss-pitr.md](cnpg-data-loss-pitr.md) — Consumer of MinIO
- [mongodb-data-loss.md](mongodb-data-loss.md) — Consumer of MinIO
- [backblaze-account-compromise.md](backblaze-account-compromise.md) — If the B2 mirror is also compromised
- [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) — If full cluster lost (Velero restore path)
