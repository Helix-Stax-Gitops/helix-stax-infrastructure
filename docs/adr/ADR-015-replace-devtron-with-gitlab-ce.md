---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "cicd", "gitlab", "devtron"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST CSF"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-015: Replace Devtron with GitLab CE as the CI/CD and platform hub

## TLDR

Replace Devtron with GitLab CE as the primary CI/CD platform for Helix Stax, eliminating Devtron's Chart Store, its embedded ArgoCD, and its broken OIDC integration in favor of GitLab's self-hosted Git, CI/CD pipelines, container registry, and compliance scanning.

**Status**: Accepted

**Decision date**: 2026-03-27

**Supersedes**: ADR-010 (Devtron + internal ArgoCD)

**Superseded by**: N/A

---

## Context

Devtron was chosen in ADR-010 as a Kubernetes-native CI/CD platform with an embedded ArgoCD and a Chart Store for Helm deployments. After operating it in production, three blockers emerged that cannot be resolved without replacing the tool entirely.

**Blocker 1 — Chart Store cannot do GitOps.** Devtron's Chart Store deploys Helm charts but reads values from its own internal database, not from a Git repository. There is no mechanism to commit Helm values to Git and have Chart Store apply them automatically. Every values change requires a manual action in the UI. This breaks the GitOps principle that Git is the single source of truth for cluster state.

**Blocker 2 — OIDC broken by design.** Devtron's OIDC integration with Zitadel produced constant authentication failures. The root cause is a 5-minute session timeout baked into the Devtron API server that cannot be configured. Every OIDC token refresh cycle hitting this timeout logs a user out. With Zitadel as the IdP, all platform operators were effectively locked out of Devtron within one working session. Workaround was to use the built-in admin account, which defeats the purpose of centralized identity.

**Blocker 3 — Vendor lock-in with no Git source.** All pipeline definitions, environment configurations, and deployment history live inside Devtron's PostgreSQL database. None of it is in Git. Migrating or auditing this state is not practical.

The cluster rebuild (2026-03-27) provided the opportunity to remove Devtron entirely while all workload namespaces were already deleted. GitLab CE was selected as the replacement because it covers source control, CI/CD, container registry, and compliance scanning in a single self-hosted binary.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Keep Devtron | Continue using Devtron with workarounds for OIDC and GitOps gaps | Already installed; team familiar with UI | GitOps impossible; OIDC broken; no Git source of truth; vendor lock-in | Negative: no audit trail in Git; manual deploy process is not reproducible; fails SOC 2 CC8.1 change management traceability |
| **Option B**: GitLab CE | Self-hosted Git + CI/CD + container registry + dependency scanning on one platform | Full GitOps; Git is source of truth; compliance scanning built in; OIDC via Zitadel supported; large community; no per-seat cost | Heavy on RAM (heart node at ~71% after install); complex initial config; bundled services (PostgreSQL, MinIO, Redis) overlap with cluster services | Positive: pipeline-as-code in Git satisfies SOC 2 CC8.1; built-in SAST/dependency scanning supports ISO 27001 A.14.2.1; audit log API satisfies NIST CSF DE.CM-3 |
| **Option C**: Forgejo | Lightweight Git hosting (Gitea fork) + separate CI runner | Minimal resource use; simple setup | No native compliance scanning; CI is a separate service; no built-in container registry | Neutral: Git audit trail present but no scanning coverage; need additional tooling to satisfy compliance controls |
| **Option D**: Keep GitHub + add GitHub Actions runner | Continue using GitHub.com for source, add self-hosted runner for CI | Familiar; zero self-hosting overhead for Git | SaaS dependency; code leaves the cluster; GitHub pricing unpredictable; cannot meet data residency requirements for future HIPAA/CMMC clients | Negative: code stored on third-party SaaS fails data residency controls; NIST 800-171 3.13.10 requires protecting CUI on controlled systems |

---

## Decision

We will use GitLab CE as the primary platform for source control, CI/CD pipelines, container registry, and dependency/SAST scanning across all Helix Stax workloads.

---

## Rationale

GitLab CE is the only option that satisfies all three requirements simultaneously: Git as the source of truth for cluster state (GitOps prerequisite), working OIDC integration with Zitadel, and built-in compliance scanning without additional tooling.

Keeping Devtron (Option A) was a non-starter. The GitOps blocker alone disqualifies it — a platform that cannot apply values from Git cannot serve as a CD system in a GitOps architecture. The OIDC timeout is a known upstream issue with no roadmap fix.

Forgejo (Option C) is viable for source control but requires assembling a CI system, container registry, and scanning tools separately. The operational overhead of maintaining four separate systems exceeds the overhead of maintaining one GitLab CE instance.

GitHub (Option D) introduces a SaaS dependency that conflicts with the self-hosted-first principle and will fail data residency controls when the first regulated client (HIPAA, CMMC) is onboarded.

GitLab CE's resource cost is real — the heart node runs at ~71% RAM after installation. This is acceptable because forge (64GB RAM) will absorb all workload deployments; heart runs only platform services. GitLab's bundled PostgreSQL, MinIO, and Redis are isolated within the GitLab process and do not conflict with cluster-deployed instances of those services.

---

## Consequences

### Positive

- Git becomes the single source of truth for all Helm values, pipeline definitions, and cluster configuration — GitOps is now architecturally possible.
- OIDC via Zitadel works correctly with GitLab's token handling, which does not have a hard session timeout.
- SAST and dependency scanning are built into the CI pipeline with no additional tooling required.
- All pipeline history, merge requests, and deploy records are queryable via the GitLab API — satisfies audit log requirements for SOC 2 and ISO 27001.
- Container registry (GitLab Registry) is bundled — Harbor deployment can be deferred until GitLab Registry is insufficient.
- No per-seat licensing cost for CE.

### Negative

- Heart node (8GB RAM) runs at ~71% memory utilization with GitLab installed. Adding further platform services to heart is constrained.
- GitLab CE is a monolithic process. Updates require a full package upgrade, not a Helm rollback.
- Bundled services (PostgreSQL, Redis, MinIO inside GitLab) are not visible to Prometheus without additional exporters configured in `/etc/gitlab/gitlab.rb`.
- GitLab Runner must be deployed separately and registered before any CI pipeline can execute.
- Repository imports from GitHub require a manual migration step.

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Deploy GitLab Runner and register with GitLab CE | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Import all GitHub repositories to GitLab | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Configure Zitadel OIDC application for GitLab | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Configure GitLab Prometheus metrics exporter in gitlab.rb | Wakeem Williams | Phase 5 | Platform Rebuild epic |
| Create CI/CD pipeline templates for Helm deployments | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Retire ADR-010 (superseded by this ADR) | Wakeem Williams | 2026-03-27 | — |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| CI/CD pipelines | All pipelines move from Devtron Chart Store to GitLab CI `.gitlab-ci.yml` files |
| Container registry | GitLab Registry replaces Harbor as the primary registry during Phase 3-4; Harbor re-evaluated in Phase 5 |
| Source control | All repositories migrate from GitHub to self-hosted GitLab CE |
| Identity (Zitadel) | New OIDC application created in Zitadel for GitLab CE SSO |
| Monitoring | GitLab internal Prometheus metrics exposed via gitlab.rb config |
| ArgoCD | Standalone ArgoCD deployed separately (ADR-018); GitLab is the Git source, ArgoCD is the deploy engine |
| Heart node | Memory headroom reduced — no additional heavy workloads should be scheduled on heart |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.12.1.2 | Change management | All infrastructure changes tracked as merge requests in GitLab with approvals, history, and rollback capability |
| ISO 27001 | A.14.2.1 | Secure development policy | GitLab CE SAST and dependency scanning run on every merge request automatically |
| ISO 27001 | A.12.4.1 | Event logging | GitLab audit log API records all user actions, pipeline executions, and access events |
| SOC 2 | CC8.1 | Change management | Pipeline-as-code in Git provides complete, auditable change history; no out-of-band deploys |
| SOC 2 | CC6.1 | Logical access controls | OIDC via Zitadel enforces centralized identity for all GitLab access |
| NIST CSF | DE.CM-3 | Monitoring personnel activity | GitLab audit log tracks all operator actions on source code and pipelines |
| NIST CSF | PR.IP-3 | Configuration change control | All Helm values and pipeline definitions stored in Git; changes require merge request approval |
| NIST CSF | ID.AM-2 | Software inventory | GitLab dependency scanning provides a continuously updated software bill of materials |
| CIS Controls v8 | 4.1 | Establish and maintain a secure configuration process | GitOps enforces that only Git-approved configurations reach the cluster |

---

## Definition of Done

- [x] All [REQUIRED] fields are filled
- [x] At least 2 options evaluated with trade-offs documented
- [x] Consequences include both positive and negative impacts
- [x] Follow-on work has been ticketed in ClickUp
- [x] Reviewed by system architect

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Cass Whitfield (System Architect) |
| **Date** | 2026-03-27 |
| **Last Reviewed** | 2026-03-27 |
| **Classification** | Internal |
| **Version** | 1.0 |
