# Recovery Runbook Index

**Last updated**: 2026-04-21
**Author**: Wakeem Williams
**Audience**: 3am on-call engineer, future operators, SOC 2 auditors
**audience::compliance** — This index is evidence for CC7.3 / A1.2 incident response preparation.

---

## First responder cheatsheet

The five most common disasters. If it's 3am, start here.

| # | What's broken | Go to |
|---|---------------|-------|
| 1 | Can't SSH to any server — SSH timeout (not refused) | [../infra/admin-lockout-recovery.md](../infra/admin-lockout-recovery.md) |
| 2 | All `*.helixstax.net` apps return CF error 1033 | [cf-tunnel-dies.md](cf-tunnel-dies.md) |
| 3 | Git push fails with `HTTP Basic: Access denied` | [gitlab-root-pat-lost.md](gitlab-root-pat-lost.md) |
| 4 | WARP says "Authentication failed", protected apps blocked | [warp-lockout.md](warp-lockout.md) |
| 5 | kubectl hangs on CP node `178.156.233.12` | [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) |

---

## Decision tree — "What's broken?"

Walk down from the top. First match wins.

```
Is the CP node (heart) reachable?
├── No → apps-cluster-cp-node-dies.md
└── Yes → continue

Does kubectl respond correctly?
├── No, returns weird state → apps-cluster-etcd-corrupted.md
└── Yes → continue

Are multiple apps down simultaneously?
├── Yes, all *.helixstax.net → cf-tunnel-dies.md
├── Yes, after a deploy → cluster-wide-rollback.md
└── No, one service → check workload-tier runbooks

Is it an auth / access problem?
├── Can't SSH (timeout) → ../infra/admin-lockout-recovery.md
├── WARP fails → warp-lockout.md
├── Git push fails → gitlab-root-pat-lost.md
├── CF Dashboard shows unfamiliar activity → cloudflare-account-compromise.md
├── Hetzner Dashboard shows unfamiliar activity → hetzner-account-compromise.md
├── B2 shows unfamiliar activity → backblaze-account-compromise.md
└── Credential was leaked → cf-access-token-compromise.md OR all-vault-credentials-lost.md

Is data wrong / missing?
├── Postgres/CNPG → cnpg-data-loss-pitr.md
├── MongoDB → mongodb-data-loss.md
├── MinIO buckets → minio-data-loss.md
├── Git repo deleted → gitlab-projects-deleted.md
├── Git history corrupt → all-git-history-corrupted.md
└── Tofu state weird → opentofu-state-corrupted.md

Is it a keys-and-secrets problem?
├── Age identity gone → age-identity-lost.md
├── Sealing key in cluster gone → sealed-secrets-sealing-key-lost.md
├── CF Admin Token dead → cf-admin-token-lost.md
├── All vault secrets gone → all-vault-credentials-lost.md

Is it an account / perimeter problem?
├── Cloudflare compromised → cloudflare-account-compromise.md
├── Hetzner compromised → hetzner-account-compromise.md
├── Backblaze compromised → backblaze-account-compromise.md
├── DNS misconfigured → cf-dns-misconfiguration.md
└── GitLab VPS dead → gitlab-origin-vps-dies.md

Is it a compliance / audit request?
├── Auditor wants evidence → soc2-evidence-production.md
└── Security incident suspected → security-incident-activation.md
```

---

## Runbooks by category

### Identity / Auth

| Runbook | Severity | RTO |
|---------|----------|-----|
| [age-identity-lost.md](age-identity-lost.md) | P0 | 4h |
| [sealed-secrets-sealing-key-lost.md](sealed-secrets-sealing-key-lost.md) | P0 | 4h |
| [gitlab-root-pat-lost.md](gitlab-root-pat-lost.md) | P1 | 30m |
| [cf-admin-token-lost.md](cf-admin-token-lost.md) | P1 | 15m |
| [cf-access-token-compromise.md](cf-access-token-compromise.md) | P1 | 15m |
| [all-vault-credentials-lost.md](all-vault-credentials-lost.md) | P0 | 2-8h |
| [warp-lockout.md](warp-lockout.md) | P1 | 15m |

### Cluster tier

| Runbook | Severity | RTO |
|---------|----------|-----|
| [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) | P0 | 2-4h |
| [apps-cluster-etcd-corrupted.md](apps-cluster-etcd-corrupted.md) | P1 | 1h |
| [gitlab-origin-vps-dies.md](gitlab-origin-vps-dies.md) | P0 | 2-4h |
| [cluster-wide-rollback.md](cluster-wide-rollback.md) | P0/P1 | 30m |

### Source / config tier

| Runbook | Severity | RTO |
|---------|----------|-----|
| [gitlab-projects-deleted.md](gitlab-projects-deleted.md) | P1 | 30m |
| [all-git-history-corrupted.md](all-git-history-corrupted.md) | P1 | 1h/repo |
| [opentofu-state-corrupted.md](opentofu-state-corrupted.md) | P1 | 2h |

### Workload tier

| Runbook | Severity | RTO |
|---------|----------|-----|
| [cnpg-data-loss-pitr.md](cnpg-data-loss-pitr.md) | P1 | 1-2h |
| [mongodb-data-loss.md](mongodb-data-loss.md) | P1 | 2h |
| [minio-data-loss.md](minio-data-loss.md) | P0/P1 | 2-8h |

### Network / perimeter

| Runbook | Severity | RTO |
|---------|----------|-----|
| [cf-tunnel-dies.md](cf-tunnel-dies.md) | P0 | 15m-1h |
| [cf-dns-misconfiguration.md](cf-dns-misconfiguration.md) | P0/P1 | 15m-2h |
| [warp-lockout.md](warp-lockout.md) | P1 | 15m |
| [../infra/admin-lockout-recovery.md](../infra/admin-lockout-recovery.md) | P1 | 30m |

### Account compromise

| Runbook | Severity | RTO |
|---------|----------|-----|
| [hetzner-account-compromise.md](hetzner-account-compromise.md) | P0 | 30m+4h |
| [cloudflare-account-compromise.md](cloudflare-account-compromise.md) | P0 | 30m+8h |
| [backblaze-account-compromise.md](backblaze-account-compromise.md) | P0 | 30m+4h |

### Compliance / audit

| Runbook | Severity | RTO |
|---------|----------|-----|
| [soc2-evidence-production.md](soc2-evidence-production.md) | P2 | 5-10 days |
| [security-incident-activation.md](security-incident-activation.md) | P0 | 30m |

---

## Existing runbooks referenced (outside `recovery/`)

These are the operational runbooks this suite links to. If you land here first, check these too.

| Runbook | Topic | State on main |
|---------|-------|---------------|
| [../incident-response.md](../incident-response.md) | Overall IR process + severity levels | Merged |
| [../backup-strategy.md](../backup-strategy.md) | Backup approach across the platform | Merged |
| [../credential-rotation-checklist.md](../credential-rotation-checklist.md) | Routine rotation procedure | Merged |
| [../escape-hatch.md](../escape-hatch.md) | Fallback access mechanisms | Merged |
| [../secrets-management.md](../secrets-management.md) | Secrets architecture reference | Merged |
| [../infra/admin-lockout-recovery.md](../infra/admin-lockout-recovery.md) | Hetzner firewall lockout | On `docs/sealed-secrets-backup` branch |
| [../control-plane-health.md](../control-plane-health.md) | Routine CP health check | On `chore/control-plane-health-check` branch |
| [../sealed-secrets-key-backup.md](../sealed-secrets-key-backup.md) | Backup the sealing key | On `docs/sealed-secrets-backup` branch |
| [../sealed-secrets-key-fingerprint.md](../sealed-secrets-key-fingerprint.md) | Verify the key | On `chore/control-plane-health-check` branch |
| [../gitlab-admin-settings.md](../gitlab-admin-settings.md) | GitLab admin config reference | On `chore/rotate-cf-admin-token-v2` branch |
| [../credential-rotation-log.md](../credential-rotation-log.md) | Rotation audit log | On `chore/rotate-cf-admin-token-v2` branch |
| [../enable-etcd-s3-after-b2-rotation.md](../enable-etcd-s3-after-b2-rotation.md) | Etcd S3 backup readiness | On `feat/etcd-s3-snapshot-readiness` branch |
| [../git-cf-access-setup.md](../git-cf-access-setup.md) | Git push via CF Access | On `feat/git-cf-access-service-token` branch |
| [../origin-restore-drill.md](../origin-restore-drill.md) | GitLab origin restore | On `feat/origin-backups-restic-b2` branch |

---

## Maintenance

- **Owner**: Wakeem Williams
- **Review cadence**: Quarterly, aligned with the DR drill schedule in [disaster-recovery-checklist.md](disaster-recovery-checklist.md)
- **When to update**:
  - After every executed drill
  - After every real incident (post-mortem step)
  - When platform architecture changes (new service, retired service, new provider)
  - When recovery commands change (kubectl APIs, CF API, Hetzner API)
- **Staleness detection**: Grep for hardcoded IPs, token prefixes, Helm chart versions; cross-check against `CLAUDE.md` on every review cycle.

---

## See also

- [disaster-recovery-checklist.md](disaster-recovery-checklist.md) — The drill schedule and RPO/RTO matrix
- [../../adr/](../../adr/) — Decision records for why these recovery paths exist
- Shared skill: `~/.claude/skills/cloudflare-infrastructure/SKILL.md` for CF-specific details
