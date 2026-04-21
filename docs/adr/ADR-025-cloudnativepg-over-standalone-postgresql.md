# ADR-025: CloudNativePG over Standalone PostgreSQL

## TLDR

Use CloudNativePG operator to run PostgreSQL on K3s instead of a standalone StatefulSet, to get automatic failover, WAL archiving, and native Prometheus metrics without manual HA configuration.

**Status**: Accepted

**Decision date**: 2026-03-24

**Note**: Retroactive ADR. CloudNativePG was selected during the initial K3s stack design on 2026-03-24. This ADR records the rationale for the record.

---

## Context

Multiple Helix Stax services require PostgreSQL: Zitadel (identity), n8n (workflow engine), and future services including Backstage and Outline. Running PostgreSQL on Kubernetes requires a decision about how to manage it.

The requirements are:
- **High availability**: At least one replica for failover. A single PostgreSQL pod failing must not cause a data outage.
- **Automated backups**: WAL archiving to object storage (MinIO). Point-in-time recovery must be possible.
- **Observability**: Prometheus metrics for query performance, replication lag, connection pool saturation.
- **Multi-tenancy**: Multiple databases (one per service) on a single cluster to avoid running separate PostgreSQL instances per service.
- **Operational simplicity**: Failover, replica promotion, and backup scheduling must not require manual intervention.

A standalone StatefulSet approach satisfies none of these requirements without significant custom automation. Kubernetes operators for PostgreSQL exist specifically to solve this gap.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: CloudNativePG | CNCF project operator for PostgreSQL. Manages clusters as a first-class K8s resource. | CNCF incubating project, active development, built-in WAL archiving to S3/MinIO, automatic failover, native Prometheus metrics via `pg_prometheus`, declarative cluster definition, excellent K3s compatibility | Requires learning CloudNativePG CRDs; backup restore requires `cnpg` CLI plugin | Satisfies HIPAA 164.312(c)(2) integrity; WAL archiving satisfies backup requirements for SOC 2 A1.2 |
| **Option B**: Standalone PostgreSQL StatefulSet | Deploy PostgreSQL as a plain K8s StatefulSet with a PersistentVolumeClaim | Simplest possible deployment, no operator dependencies, fully understood | No automatic failover, manual backup scripts required, no built-in Prometheus metrics, replica management is manual | Fails HA requirements; manual backup process creates gap in SOC 2 A1.2 |
| **Option C**: Zalando Postgres Operator | Mature PostgreSQL operator from Zalando | Battle-tested in production at Zalando, supports Patroni for HA | Heavier footprint, more complex configuration, Patroni adds an extra coordination layer; less active upstream development in 2024 | Same compliance posture as CloudNativePG |
| **Option D**: CrunchyData PGO (Postgres Operator) | Enterprise PostgreSQL operator from CrunchyData | Very mature, used in OpenShift environments, strong backup tooling via pgBackRest | Complex CRD surface area, heavier than CloudNativePG, CrunchyData's focus is OpenShift not K3s | Same compliance posture; more complex to operate on K3s |

---

## Decision

We will use CloudNativePG to manage all PostgreSQL instances on K3s. Each service requiring PostgreSQL gets a dedicated `Cluster` resource (separate primary + replica) in its own namespace, connected to MinIO for WAL archiving.

**Cluster topology (per service):**
```yaml
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: {service}-pg
  namespace: {service-namespace}
spec:
  instances: 2          # 1 primary + 1 replica
  storage:
    size: 10Gi          # Adjusted per service
  backup:
    barmanObjectStore:
      destinationPath: s3://postgres-backups/{service}/
      endpointURL: http://minio.storage.svc:9000
      s3Credentials:
        accessKeyId:
          name: minio-backup-secret
          key: ACCESS_KEY
        secretAccessKey:
          name: minio-backup-secret
          key: SECRET_KEY
    retentionPolicy: 30d
```

**Services using CloudNativePG:**
- Zitadel (identity namespace)
- n8n (automation namespace)
- Backstage (portal namespace, Phase 3+)
- Outline (knowledge namespace, Phase 3+)

**GitLab CE is excluded**: GitLab CE bundles its own PostgreSQL instance managed by the omnibus package. That instance is not managed by CloudNativePG.

---

## Rationale

CloudNativePG is the only operator among the evaluated options that is both CNCF-governed and designed natively for Kubernetes (not ported from a VM-era HA tool like Patroni). It treats PostgreSQL clusters as Kubernetes resources, making failover and backup configuration declarative and GitOps-compatible. The WAL archiving to MinIO satisfies backup requirements without writing custom scripts. Native Prometheus metrics via `PodMonitor` integrate directly with the existing Prometheus stack. For a K3s cluster managed by one operator, CloudNativePG's operational simplicity is the decisive factor.

---

## Consequences

### Positive

- Automatic failover — replica is promoted to primary within 30 seconds of primary failure
- WAL archiving to MinIO enables point-in-time recovery to any second within the 30-day retention window
- Native Prometheus metrics without sidecar exporters
- Declarative cluster definition compatible with GitOps (ArgoCD syncs CloudNativePG Cluster resources)
- Connection pooling via PgBouncer available as a first-class CloudNativePG resource
- `cnpg` kubectl plugin provides backup status, failover triggers, and cluster health checks

### Negative

- `instances: 2` means failover requires replica promotion — brief write unavailability (~30 seconds) during primary failure
- WAL archiving requires MinIO to be running before PostgreSQL clusters are created (MinIO is a prerequisite)
- `cnpg` CLI plugin must be installed on the operator's workstation for backup restore operations
- CloudNativePG CRD surface area is larger than a plain StatefulSet — operators must learn `Cluster`, `Backup`, `ScheduledBackup`, and `Pooler` resources
- GitLab CE manages its own PostgreSQL — CNPG backup does not cover GitLab's data

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Deploy MinIO before CNPG clusters (prerequisite) | Wakeem Williams | 2026-04-13 | Platform Rebuild Phase 5 |
| Deploy CloudNativePG operator via Helm | Wakeem Williams | 2026-04-13 | Platform Rebuild Phase 5 |
| Create Cluster resources for Zitadel and n8n | Wakeem Williams | 2026-04-20 | TBD |
| Configure ScheduledBackup (daily full, 30-day retention) | Wakeem Williams | 2026-04-20 | TBD |
| Install `cnpg` kubectl plugin on operator workstations | Wakeem Williams | 2026-04-13 | TBD |
| Add PodMonitor resources for Prometheus scraping | Wakeem Williams | 2026-04-20 | TBD |
| Test failover: cordon primary node, verify replica promotion | Wakeem Williams | 2026-04-27 | TBD |
| Test restore: perform a point-in-time recovery from MinIO WAL | Wakeem Williams | 2026-04-27 | TBD |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| CloudNativePG operator | New — manages all PostgreSQL clusters on K3s |
| Zitadel | Uses CNPG-managed cluster in `identity` namespace |
| n8n | Uses CNPG-managed cluster in `automation` namespace |
| MinIO | Prerequisites for CNPG WAL archiving — must be deployed first |
| Prometheus | Scrapes CNPG PodMonitor for PostgreSQL metrics |
| Grafana | Displays CNPG dashboards (dashboard ID 20417 from Grafana community) |
| ArgoCD | Syncs CNPG Cluster, Backup, and ScheduledBackup resources from Git |
| GitLab CE | Not affected — uses its own omnibus-managed PostgreSQL |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| SOC 2 | A1.2 | Availability — recovery time objectives | Automatic failover satisfies RTO; WAL archiving satisfies RPO of near-zero data loss |
| SOC 2 | CC9.1 | Risk management — business continuity | Daily scheduled backups to MinIO with 30-day retention cover database recovery scenarios |
| ISO 27001 | A.12.3.1 | Information backup | WAL archiving provides continuous backup; ScheduledBackup provides daily full backup |
| HIPAA | 164.312(c)(2) | Integrity controls | Replication ensures data integrity; automatic failover prevents data loss on primary failure |
| NIST CSF 2.0 | RC.RP-1 | Recovery plan execution | CNPG point-in-time recovery tested and documented in runbook provides executable recovery procedure |
| CIS Controls v8 | 11.3 | Data recovery and availability | Automated WAL archiving to off-cluster MinIO storage meets data recovery control requirements |

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Cass Whitfield (System Architect) |
| **Date** | 2026-03-24 |
| **Last Reviewed** | 2026-03-27 |
| **Classification** | Internal |
| **Version** | 1.0 |
