# ADR-021: GitLab CI + ArgoCD Architecture

## TLDR

Use GitLab CI for build and test, ArgoCD for GitOps deployment to K3s — separating concerns between the CI pipeline and the CD engine.

**Status**: Accepted

**Decision date**: 2026-03-27

---

## Context

Helix Stax replaced Devtron on 2026-03-27 after discovering that Devtron's Chart Store could not support GitOps with Git-sourced Helm values. The CI/CD stack needed a full rethink.

The replacement must satisfy several requirements:
- **Git as source of truth**: All deployed state must be traceable to a Git commit. No console-driven deploys.
- **Separation of concerns**: Build-time concerns (compiling, testing, image pushing) belong in CI. Deployment-state concerns (drift detection, self-healing, sync) belong in CD.
- **Auditability**: Every deployment must produce a traceable record for SOC 2 CC8.1 and ISO 27001 A.12.1.2.
- **Self-hosted**: No SaaS CI/CD. GitLab CE runs on heart (178.156.233.12) via Ansible-installed Linux package.
- **GitOps enforcement**: Operators must not be able to deploy by running `kubectl apply` or pushing directly to the cluster outside of ArgoCD.

The architecture decision is: what tooling handles CI, what handles CD, and whether they should be the same tool or separate tools.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: GitLab CI + ArgoCD | GitLab CI builds/tests/pushes images; ArgoCD handles GitOps sync from manifest repo | Clear separation of concerns, proven pattern, GitLab has native ArgoCD integration, ArgoCD is K8s-native | Two tools to operate and maintain | Strong audit trail across both tools; satisfies CC8.1, A.12.1.2, PR.IP-3 |
| **Option B**: GitLab CI only (GitLab Agent) | GitLab CI handles both build and deploy via GitLab Kubernetes Agent | Single tool, unified UI | GitLab Agent ties CD to GitLab availability; less visibility into drift; pull-based GitOps weaker than ArgoCD | Audit trail exists but drift detection is limited |
| **Option C**: ArgoCD only | ArgoCD handles CI via ApplicationSets and Helm hooks | Minimal tooling | ArgoCD is not a CI system; no build pipeline, test running, or image publishing support | Incomplete — no CI audit trail |
| **Option D**: FluxCD + GitLab CI | FluxCD as the GitOps engine alongside GitLab CI | Lighter weight than ArgoCD, CNCF graduated | No UI, weaker RBAC, less operator familiarity; Flux v2 requires Flux CLI for visibility | Same compliance posture, harder to operate |

---

## Decision

We will use GitLab CI for CI (build, test, image push to Harbor, manifest update) and ArgoCD deployed standalone on K3s for CD (GitOps sync, drift detection, self-healing).

**Pipeline flow:**
```
Developer pushes to GitLab
  -> GitLab CI pipeline triggers
    -> Build container image
    -> Run tests
    -> Push image to Harbor
    -> Update image tag in manifest repo (Git commit)
      -> ArgoCD detects manifest change
        -> ArgoCD syncs desired state to K3s
          -> Kubernetes admission (Kyverno) validates
            -> Pod created or rejected
```

**Key constraints:**
- GitLab CI pipelines are the only path to updating image tags in the manifest repo. No direct manifest edits outside CI.
- ArgoCD is the only path to applying manifests to the cluster. No direct `kubectl apply` in production namespaces.
- Auto-sync is enabled for non-production namespaces. Production requires manual sync approval.
- ArgoCD self-heal is enabled — it will revert any out-of-band cluster state changes.

---

## Rationale

GitLab CI and ArgoCD each do one thing well. Combining them produces a pipeline where CI owns the artifact (the image and its tag) and CD owns the running state (what is deployed and whether it matches Git). Trying to handle both in GitLab CI via the GitLab Agent conflates these concerns and weakens the GitOps guarantee: if GitLab is unavailable, the cluster state cannot self-heal because the CD engine depends on the CI platform. Separating them means ArgoCD continues to enforce Git state even when GitLab is down for maintenance.

FluxCD is a credible alternative but lacks ArgoCD's UI and RBAC granularity, which matters for the multi-team environment Helix Stax is building toward.

---

## Consequences

### Positive

- Clean separation: CI owns artifacts, CD owns cluster state
- ArgoCD self-heals cluster drift regardless of GitLab availability
- Full audit trail: GitLab CI logs + ArgoCD sync history + Git commit history
- ArgoCD UI provides deployment status visibility without `kubectl` access
- GitLab native ArgoCD integration allows sync status in merge requests

### Negative

- Two tools to install, upgrade, and monitor
- GitLab Runner must be configured and maintained on K3s
- Manifest repo structure must be designed carefully to avoid ArgoCD sync storms on mass-update commits
- ArgoCD RBAC must be configured to prevent developers from triggering production syncs directly

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Deploy standalone ArgoCD via Helm on K3s | Wakeem Williams | 2026-04-06 | Platform Rebuild Phase 3 |
| Configure ArgoCD ApplicationSets for all services | Wakeem Williams | 2026-04-13 | TBD |
| Install and register GitLab Runner on K3s | Wakeem Williams | 2026-04-13 | TBD |
| Create CI pipeline templates in GitLab (build, test, push, manifest-update) | Wakeem Williams | 2026-04-20 | TBD |
| Import GitHub repos to GitLab | Wakeem Williams | 2026-04-06 | TBD |
| Define manifest repo branch protection and ArgoCD sync policy per environment | Wakeem Williams | 2026-04-20 | TBD |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| GitLab CE | Primary CI platform — pipelines, image builds, manifest commits |
| ArgoCD (standalone) | New — deployed separately, sole GitOps CD engine |
| Devtron | Removed — replaced by GitLab CI + ArgoCD |
| Harbor | Container registry — receives images from GitLab CI |
| K3s cluster | Deployment target — all state managed via ArgoCD only |
| Kyverno | Admission controller — validates image signatures at pod creation |
| Manifest repo (helix-stax-infrastructure) | Source of truth for all Kubernetes desired state |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| SOC 2 | CC8.1 | Change management | GitLab CI + ArgoCD sync history provides complete, auditable change record for every deployment |
| ISO 27001 | A.12.1.2 | Change management | Git commit history and ArgoCD application history record who changed what and when |
| NIST CSF 2.0 | PR.IP-3 | Configuration change control | ArgoCD self-heal detects and corrects configuration drift against Git source of truth |
| NIST CSF 2.0 | DE.CM-3 | Personnel activity monitoring | GitLab CI pipeline logs record every build and deploy trigger with actor identity |
| CIS Controls v8 | 4.1 | Secure configuration management | GitOps prevents ad-hoc manual deployments; all changes traceable to Git |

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
