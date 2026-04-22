# Recovery: CloudNativePG Data Loss / PITR

**Scenario**: A CNPG cluster (PostgreSQL) has lost data — accidental `DELETE` without `WHERE`, failed migration, application bug, or user error. The cluster itself is healthy; data is wrong. Point-in-Time Recovery (PITR) via base backup + WAL replay to a pre-incident timestamp is the recovery path.

**Severity**: P1 — Cluster responsive, data integrity compromised.

**RTO target**: 1-2 hours (depends on DB size and WAL volume since base backup)
**RPO target**: 1 WAL segment (~16MB) — typically seconds

---

## Symptoms

- Application reports missing rows, incorrect values, or reference integrity errors
- User or operator admits to a destructive query
- Audit log shows a DELETE/UPDATE/TRUNCATE with large affected row count
- A migration dropped a column or table that shouldn't have been dropped

---

## Prerequisites

- CNPG cluster name and namespace (e.g., `helix-apps` in `cnpg-system`)
- Base backup in MinIO (path: `s3://cnpg-backups/helix-apps/base/`)
- WAL archive accessible (same bucket, `wal/` prefix)
- CNPG superuser access or `kubectl` with edit on `Cluster` CRDs
- Exact timestamp of the incident (from app logs, audit trail, user testimony)

---

## Diagnosis

1. Identify incident timestamp precisely:
   ```bash
   # Postgres audit log (if enabled)
   kubectl -n <app-ns> logs -l app=<app> --since 24h | grep -iE "delete|truncate|drop" | head
   ```
2. Confirm base backups exist:
   ```bash
   kubectl -n cnpg-system get backups
   ```
3. Confirm WAL archiving is current:
   ```bash
   kubectl -n cnpg-system get cluster helix-apps -o jsonpath='{.status.firstRecoverabilityPoint}{"\n"}{.status.lastArchivedWAL}'
   ```
4. Choose a recovery timestamp — pick **1 minute before** the destructive query.

---

## Recovery procedure

### Path A — Create a fresh cluster from PITR (preferred, non-destructive)

This creates a second cluster with the pre-incident state. You can inspect before swapping.

1. Create a new `Cluster` CRD for recovery:
   ```yaml
   apiVersion: postgresql.cnpg.io/v1
   kind: Cluster
   metadata:
     name: helix-apps-recovered
     namespace: cnpg-system
   spec:
     instances: 1
     storage:
       size: <same-as-source>
     bootstrap:
       recovery:
         source: helix-apps
         recoveryTarget:
           targetTime: "2026-04-21T14:30:00-04:00"  # 1 min before incident
     externalClusters:
       - name: helix-apps
         barmanObjectStore:
           destinationPath: s3://cnpg-backups/helix-apps
           s3Credentials:
             accessKeyId:
               name: minio-creds
               key: ACCESS_KEY_ID
             secretAccessKey:
               name: minio-creds
               key: SECRET_ACCESS_KEY
           wal:
             compression: gzip
   ```
2. Apply:
   ```bash
   kubectl apply -f recovery-cluster.yaml
   ```
3. Wait for cluster to bootstrap (may take 10-60 min depending on DB size):
   ```bash
   kubectl -n cnpg-system get cluster helix-apps-recovered -w
   # Wait for: phase: "Cluster in healthy state"
   ```
4. Connect to the recovered cluster and verify data:
   ```bash
   kubectl -n cnpg-system exec -it helix-apps-recovered-1 -- psql -U postgres
   ```
5. Extract the lost data (if you want to merge back to production rather than swap clusters):
   ```sql
   COPY (SELECT * FROM <table> WHERE <predicate>) TO '/tmp/recovered.csv' CSV HEADER;
   ```
6. Load into the live cluster:
   ```bash
   kubectl -n cnpg-system cp helix-apps-recovered-1:/tmp/recovered.csv /tmp/recovered.csv
   kubectl -n cnpg-system cp /tmp/recovered.csv helix-apps-1:/tmp/recovered.csv
   kubectl -n cnpg-system exec -it helix-apps-1 -- psql -U postgres -c "\COPY <table> FROM '/tmp/recovered.csv' CSV HEADER"
   ```
7. After confirming live cluster has correct data, delete the recovery cluster:
   ```bash
   kubectl -n cnpg-system delete cluster helix-apps-recovered
   ```

### Path B — Full cluster swap (destructive, only if whole cluster is corrupt)

If data corruption is cluster-wide, not table-level:

1. Scale down all consumers:
   ```bash
   kubectl -n <app-ns> scale deployment <app> --replicas=0
   ```
2. Rename live cluster for safety:
   ```bash
   kubectl -n cnpg-system patch cluster helix-apps --type=json -p '[{"op": "replace", "path": "/metadata/name", "value": "helix-apps-broken"}]'
   # Note: renaming clusters is complex; easier to just keep it and create a new one with a different name, then swap service targets
   ```
3. Create recovery cluster per Path A.
4. Update application Secrets / configmaps to point to the new cluster's service.
5. Scale apps back up:
   ```bash
   kubectl -n <app-ns> scale deployment <app> --replicas=<n>
   ```

---

## Verification

1. Recovered cluster phase = `Cluster in healthy state`:
   ```bash
   kubectl -n cnpg-system get cluster helix-apps-recovered -o jsonpath='{.status.phase}'
   ```
2. Row counts on key tables match pre-incident expectations (compare with application metrics or user reports):
   ```sql
   SELECT schemaname, tablename, n_live_tup FROM pg_stat_user_tables ORDER BY n_live_tup DESC LIMIT 20;
   ```
3. Application integration tests pass against the recovered data.
4. WAL archiving resumes on the live cluster (verify `lastArchivedWAL` advances).

---

## Post-recovery

- **audience::compliance** — Log the incident. Include: root cause, timestamp used for PITR, data loss window, systems affected.
- If the incident was a destructive query, review why it was allowed:
  - Was the user in `superuser` role when they should have been `readonly`?
  - Was it run against prod when staging was intended?
  - Add tooling: `pgwatch` or psql-friendly guardrails (e.g., require `--force` env var for dangerous queries)
- Schedule a PITR drill within 30 days to validate the procedure.
- Review WAL retention — is it long enough to cover your RTO detection window?

---

## Related runbooks

- [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) — If CNPG is down due to cluster issue
- [mongodb-data-loss.md](mongodb-data-loss.md) — Similar procedure for Mongo
- [minio-data-loss.md](minio-data-loss.md) — If the backup store itself is affected
- [cluster-wide-rollback.md](cluster-wide-rollback.md) — If a bad deploy caused the issue
