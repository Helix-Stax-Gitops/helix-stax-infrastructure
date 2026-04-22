# Disaster Recovery Checklist & Drill Schedule

**Last updated**: 2026-04-21
**Owner**: Wakeem Williams
**audience::compliance** — This document is evidence for SOC 2 A1.2 (availability), A1.3 (recovery testing), and ISO 27001 A.17 (business continuity).

---

## Purpose

Define what recovery paths exist, what we'd lose if we executed each today, and when we test each one. Running these drills quarterly is the difference between "we documented it" and "we proved it works."

---

## Data loss exposure — "If we lost X right now, what would we lose?"

| System | Backup mechanism | Current RPO | Current RTO | If we lost it today |
|--------|-------------------|-------------|-------------|---------------------|
| CNPG (Postgres) | Base backup to MinIO + WAL archive | 5 min | 1-2h | Seconds to minutes of recent transactions |
| MongoDB | `mongodump` CronJob → MinIO | 1h | 2h | Up to 1 hour of messages/rooms in Rocket.Chat |
| MinIO | B2 replication (mirror) | 15 min | 2-8h | Objects written since last replication tick |
| Etcd (apps cluster) | Native snapshot → B2 | 5 min | 1-2h | 5 minutes of cluster state |
| GitLab origin | restic → B2 | 1h | 2-4h | Up to 1 hour of commits, issues, MR comments |
| Sealed Secrets sealing key | Weekly CronJob + age encryption → B2 | 7 days | 4h | None if rotation happens after backup |
| Vault (CF Secrets Store) | **No automated export** `[NEEDS USER INPUT]: schedule this` | Unbounded | 8h | Every secret since last manual export |
| OpenTofu state | R2 bucket (versioning status unknown) | Unknown | 2h | Current state if versioning disabled |

### Gaps in backup posture

| Gap | Impact | Owner action |
|-----|--------|--------------|
| No automated vault export | A vault wipe has no recovery path | Schedule weekly `wrangler secret list` + offline store |
| OpenTofu R2 versioning unconfirmed | Accidental `tofu apply` overwrites state | Enable bucket versioning in CF Dashboard |
| No offsite copy of age identity | Lost identity = useless backups | Split age identity across 3 locations |
| CF Secrets Store is single-provider | Full CF outage = vault unreachable | Consider secondary store (1Password CLI, Bitwarden) |

---

## Drill schedule

Run one drill per quarter. Rotate through recovery categories. Each drill produces a dated PASS/FAIL entry in this file.

### Q1 — Identity & secrets

| Drill | Target runbook | Success criteria |
|-------|----------------|------------------|
| Rotate all CF API tokens | [cf-admin-token-lost.md](cf-admin-token-lost.md) | All consumers work with new tokens; zero drift |
| Rotate GitLab root PAT | [gitlab-root-pat-lost.md](gitlab-root-pat-lost.md) | ArgoCD syncs with new PAT; old revoked |
| Restore sealing key from backup | [sealed-secrets-sealing-key-lost.md](sealed-secrets-sealing-key-lost.md) (Path A) | Sealed Secret applies without error |
| Regenerate age identity | [age-identity-lost.md](age-identity-lost.md) (Path A) | New backup decrypts with new identity |

### Q2 — Cluster & source

| Drill | Target runbook | Success criteria |
|-------|----------------|------------------|
| Etcd snapshot restore (in staging) | [apps-cluster-etcd-corrupted.md](apps-cluster-etcd-corrupted.md) (Path B) | Cluster state at chosen timestamp |
| GitLab origin restore drill | [../origin-restore-drill.md](../origin-restore-drill.md) + [gitlab-origin-vps-dies.md](gitlab-origin-vps-dies.md) | Fresh VPS has all repos intact |
| Git repo restore from local clone | [gitlab-projects-deleted.md](gitlab-projects-deleted.md) (Path B) | Project restored with full history |
| OpenTofu state version rollback | [opentofu-state-corrupted.md](opentofu-state-corrupted.md) (Path A) | `tofu plan` matches pre-corruption output |

### Q3 — Workload data

| Drill | Target runbook | Success criteria |
|-------|----------------|------------------|
| CNPG PITR | [cnpg-data-loss-pitr.md](cnpg-data-loss-pitr.md) (Path A) | Recovered cluster contains pre-incident row |
| MongoDB collection restore | [mongodb-data-loss.md](mongodb-data-loss.md) (Path A) | Document count matches pre-incident |
| MinIO bucket sync from B2 | [minio-data-loss.md](minio-data-loss.md) (Path D) | Object counts match B2 mirror |
| Cluster-wide rollback via git revert | [cluster-wide-rollback.md](cluster-wide-rollback.md) (Path A) | All ArgoCD apps return to Healthy |

### Q4 — Perimeter & account compromise

| Drill | Target runbook | Success criteria |
|-------|----------------|------------------|
| CF Tunnel restart drill | [cf-tunnel-dies.md](cf-tunnel-dies.md) (Path A) | Apps reachable within 5 min |
| DNS revert from OpenTofu | [cf-dns-misconfiguration.md](cf-dns-misconfiguration.md) (Path A) | Zero drift after apply |
| WARP re-enrollment | [warp-lockout.md](warp-lockout.md) (Path A) | SSO flow completes, token issued |
| Tabletop: Cloudflare compromise | [cloudflare-account-compromise.md](cloudflare-account-compromise.md) | Walkthrough every phase with team (no destructive actions) |
| Tabletop: Security incident activation | [security-incident-activation.md](security-incident-activation.md) | Timeline file created, Phase 0-2 executed mentally |

---

## Drill log

Record every executed drill here. This is evidence for auditors.

| Date | Drill | Result | Notes | Issues opened |
|------|-------|--------|-------|---------------|
| TBD | | | | |

### Historical drills (from existing runbooks — import as context)

| Date | Drill | Result | Source |
|------|-------|--------|--------|
| See | GitLab origin restore drill #3 | PASS | `origin-restore-drill.md` on `feat/origin-backups-restic-b2` |

---

## Red-team scenarios (tabletop only, no production actions)

Conduct annually with the team. No commands executed. Walk through the decision tree.

| Scenario | Runbooks exercised |
|----------|---------------------|
| "A former contractor posts a CF Admin Token to HN" | cf-admin-token-lost + security-incident-activation + all-vault-credentials-lost |
| "Hetzner suspends your account due to a payment dispute" | hetzner-account-compromise (variant) + apps-cluster-cp-node-dies |
| "A ransomware payload appears in `/var/opt/gitlab/`" | gitlab-origin-vps-dies + security-incident-activation + all-git-history-corrupted |
| "Your workstation is stolen with an active WARP session" | warp-lockout + cf-access-token-compromise + all-vault-credentials-lost |
| "A customer demands SOC 2 evidence with 3-day deadline" | soc2-evidence-production |

---

## Recovery readiness score

Self-assess quarterly. Each question scored 0 (no), 1 (partial), 2 (yes). Total /20.

| Question | Target answer | Current |
|----------|---------------|---------|
| Every data store has a tested restore procedure | Yes | Partial (no full drill for MongoDB yet) |
| Every credential has a documented rotation path | Yes | Partial (Stripe/Telnyx tokens lack runbooks) |
| Age identity exists in ≥3 offline locations | Yes | No (single location `[NEEDS USER INPUT]`) |
| Vault has automated weekly export | Yes | No |
| OpenTofu R2 bucket has versioning enabled | Yes | Unknown `[NEEDS USER INPUT]` |
| Etcd snapshot CronJob runs and uploads to B2 | Yes | Partial (`enable-etcd-s3-after-b2-rotation.md` not merged) |
| DR drill executed within last 90 days | Yes | No (suite just built) |
| Every account has hardware-key 2FA | Yes | Partial |
| Every admin-scoped token has expiry ≤ 1 year | Yes | Unknown — audit pending |
| Incident response runbook tested with real fire drill | Yes | No |

**Current score**: ~7/20 — substantial gaps, prioritize Q1 drills.

---

## Change log

- **2026-04-21** — Created by stax-scribe-l3. Initial drill schedule and 24 new recovery runbooks.

---

## Related

- [INDEX.md](INDEX.md) — All recovery runbooks
- [../incident-response.md](../incident-response.md) — General IR process
- [../backup-strategy.md](../backup-strategy.md) — Backup approach
- [../credential-rotation-checklist.md](../credential-rotation-checklist.md) — Rotation routine
