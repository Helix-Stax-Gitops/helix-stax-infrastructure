# Recovery: MongoDB Data Loss

**Scenario**: A MongoDB cluster (e.g., powering Rocket.Chat) has lost data — dropped collection, bad migration, application bug, malicious query. The cluster runs; data is wrong.

**Severity**: P1 (Rocket.Chat is non-critical) to P0 (if a client relies on the data)

**RTO target**: 2 hours
**RPO target**: Last successful `mongodump` (typically 1 hour)

---

## Symptoms

- Rocket.Chat UI: missing rooms, missing messages, user list empty
- Application log: `collection not found`, `duplicate key` after supposed delete
- MongoDB log: `drop collection` or `dropDatabase` command executed
- Prometheus metric `mongodb_mongod_db_collections_total` dropped

---

## Prerequisites

- MongoDB root password (CF Secrets Store: `MONGODB_ROOT_PASSWORD`)
- Most recent `mongodump` archive in MinIO: `s3://mongo-backups/`
- `mongorestore` CLI available (from the mongo operator sidecar or a local `mongo-tools` pod)
- Kubectl access
- Incident timestamp

---

## Diagnosis

1. Confirm data loss scope:
   ```bash
   kubectl -n mongodb exec -it mongodb-0 -- mongosh -u root -p <pw> --authenticationDatabase admin \
     --eval "db.adminCommand('listDatabases')"
   ```
2. Identify which collections / databases are affected:
   ```bash
   kubectl -n mongodb exec -it mongodb-0 -- mongosh -u root -p <pw> --authenticationDatabase admin \
     --eval "use rocketchat; db.getCollectionNames()"
   ```
3. List available backups:
   ```bash
   kubectl -n mongodb exec -it mongo-backup-pod -- aws s3 ls s3://mongo-backups/ --endpoint-url http://minio.minio:9000
   ```
4. If Rocket.Chat oplog is still intact and the destructive op was recent, oplog replay may be possible (advanced).

---

## Recovery procedure

### Path A — Collection-level restore from mongodump

1. Download the most recent backup:
   ```bash
   kubectl -n mongodb exec -it mongo-backup-pod -- \
     aws s3 cp s3://mongo-backups/latest.archive /tmp/mongo.archive \
     --endpoint-url http://minio.minio:9000
   ```
2. Restore only the affected collection into a staging database:
   ```bash
   kubectl -n mongodb exec -it mongo-backup-pod -- \
     mongorestore --uri="mongodb://root:<pw>@mongodb-0.mongodb:27017/?authSource=admin" \
     --archive=/tmp/mongo.archive \
     --nsInclude="rocketchat.messages" \
     --nsFrom="rocketchat.messages" \
     --nsTo="rocketchat_staging.messages"
   ```
3. Inspect the staged collection:
   ```bash
   kubectl -n mongodb exec -it mongodb-0 -- mongosh -u root -p <pw> --authenticationDatabase admin \
     --eval "use rocketchat_staging; db.messages.countDocuments({})"
   ```
4. Merge back to production (copy documents by filter):
   ```bash
   kubectl -n mongodb exec -it mongodb-0 -- mongosh -u root -p <pw> --authenticationDatabase admin <<'EOF'
   use rocketchat_staging;
   db.messages.find({ts: {$gte: ISODate("2026-04-21T00:00:00Z")}}).forEach(doc => {
     db.getSiblingDB("rocketchat").messages.insertOne(doc);
   });
   EOF
   ```
5. Drop the staging database:
   ```bash
   kubectl -n mongodb exec -it mongodb-0 -- mongosh -u root -p <pw> --authenticationDatabase admin \
     --eval "use rocketchat_staging; db.dropDatabase()"
   ```

### Path B — Full database restore (destructive)

If the entire database is gone and no partial merge is needed:

1. Scale down consumers (Rocket.Chat):
   ```bash
   kubectl -n rocketchat scale deployment rocketchat --replicas=0
   ```
2. Drop the affected database (confirm empty first):
   ```bash
   kubectl -n mongodb exec -it mongodb-0 -- mongosh -u root -p <pw> --authenticationDatabase admin \
     --eval "use rocketchat; db.dropDatabase()"
   ```
3. Restore from archive:
   ```bash
   kubectl -n mongodb exec -it mongo-backup-pod -- \
     mongorestore --uri="mongodb://root:<pw>@mongodb-0.mongodb:27017/?authSource=admin" \
     --archive=/tmp/mongo.archive \
     --nsInclude="rocketchat.*"
   ```
4. Scale back up:
   ```bash
   kubectl -n rocketchat scale deployment rocketchat --replicas=1
   ```

### Path C — Oplog replay (advanced, if oplog hasn't been overwritten)

1. Find the oplog window:
   ```bash
   kubectl -n mongodb exec -it mongodb-0 -- mongosh -u root -p <pw> --authenticationDatabase admin \
     --eval "db.getSiblingDB('local').oplog.rs.find().sort({\$natural: 1}).limit(1); db.getSiblingDB('local').oplog.rs.find().sort({\$natural: -1}).limit(1)"
   ```
2. If the incident falls within the oplog window, use `mongodump --oplog` + `mongorestore --oplogReplay --oplogLimit=<ts-before-incident>` against a staging DB, then merge. This is complex — only attempt with mongo expertise.

---

## Verification

1. Document counts match expectation:
   ```javascript
   db.messages.countDocuments({})
   db.rooms.countDocuments({})
   db.users.countDocuments({})
   ```
2. Application functional test — Rocket.Chat loads, users log in, known rooms visible.
3. No errors in MongoDB or application logs:
   ```bash
   kubectl -n mongodb logs mongodb-0 --since 5m | grep -iE "error|fail"
   kubectl -n rocketchat logs -l app=rocketchat --since 5m | grep -iE "error|fail"
   ```

---

## Post-recovery

- **audience::compliance** — Log the incident including data loss window and root cause.
- Verify backup CronJob is running and uploading to MinIO:
  ```bash
  kubectl -n mongodb get cronjob mongodb-backup
  ```
- If backup interval (typically 1 hour) doesn't meet RPO, tighten it.
- Review RBAC — who could have dropped the collection? Reduce to least-privilege.
- Consider enabling `authz` logging for audit trail.
- Schedule a restore drill within 30 days.

---

## Related runbooks

- [cnpg-data-loss-pitr.md](cnpg-data-loss-pitr.md) — Postgres equivalent
- [minio-data-loss.md](minio-data-loss.md) — If the backup store itself is affected
- [cluster-wide-rollback.md](cluster-wide-rollback.md) — If a deploy caused the issue
