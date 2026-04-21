---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "gitops", "argocd", "cd", "gitlab"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST CSF"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-018: Deploy standalone ArgoCD for GitOps continuous delivery

## TLDR

Deploy ArgoCD as a standalone Helm release in the cluster to serve as the GitOps CD layer, with GitLab CI handling build and test and ArgoCD pulling manifests from GitLab Git repositories to deploy to K3s — replacing the embedded ArgoCD that was removed with Devtron.

**Status**: Accepted

**Decision date**: 2026-03-27

**Supersedes**: ADR-010 (Devtron's embedded ArgoCD is removed; standalone ArgoCD takes its place)

**Superseded by**: N/A

---

## Context

Devtron embedded ArgoCD as an internal component and exposed it through Devtron's UI. When Devtron was removed (ADR-015), the ArgoCD instance was deleted with it. The cluster now has no GitOps CD mechanism.

The platform's deployment model requires a pull-based GitOps system. The design is:
- **GitLab CI** handles the build pipeline: lint, test, build container image, push to GitLab Registry, update the Helm values file in the GitOps repository with the new image tag.
- **ArgoCD** watches the GitOps repository for changes and applies them to the cluster.

This split (CI builds, CD deploys) is a deliberate architectural choice. It means the CI system never has `kubectl` access to the cluster and cannot push changes directly. All cluster changes flow through ArgoCD's reconciliation loop, providing drift detection, rollback capability, and a full audit trail of what was deployed and when.

ArgoCD was included in Devtron's embedded installation. Its operational characteristics are proven on this cluster. The question is how to deploy it standalone and which CD tooling to use.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: GitLab Agent for Kubernetes (GitLab KAS) | GitLab's native K8s agent handles CD by connecting directly to the GitLab API server | Native GitLab integration; no additional tool to operate; pipeline permissions managed in GitLab | GitLab KAS requires Flux as the GitOps engine behind it — this is not pure GitLab CD; adds Flux as a dependency; less community documentation than ArgoCD standalone | Neutral: Flux + GitLab KAS is a valid stack but adds two tools where one would suffice |
| **Option B**: FluxCD | Standalone Flux deployment watching GitLab repositories | Lightweight; built on Kubernetes controllers; good multi-tenancy model | Less intuitive UI than ArgoCD; no multi-source Applications; smaller community for troubleshooting; no native Helm diff preview | Neutral: satisfies GitOps requirements; fewer compliance-relevant features (no built-in audit log per Application sync) |
| **Option C**: ArgoCD standalone | Deploy ArgoCD via the `argo-cd` Helm chart; connect to GitLab as the Git source | Already proven in this cluster (was embedded in Devtron); large community; multi-source Applications supported; Web UI with sync history and diff view; ApplicationSet controller for templated deployments; RBAC integrated with Zitadel OIDC | Adds RAM overhead to the cluster (~256MB for core components); requires separate Helm release from GitLab | Positive: per-Application sync history satisfies SOC 2 CC8.1 change management; RBAC + OIDC satisfies SOC 2 CC6.1; diff view enables pre-deploy review |

---

## Decision

We will deploy ArgoCD standalone via the `argo-cd` Helm chart. ArgoCD will watch the `helix-stax-infrastructure` GitLab repository for changes to Helm values files and apply them to the cluster. GitLab CI builds images; ArgoCD deploys them.

---

## Rationale

GitLab KAS (Option A) requires Flux to handle the actual GitOps reconciliation. Choosing KAS means operating both GitLab KAS and Flux — two systems instead of one — for a cluster where a standalone ArgoCD covers the same requirement with a single Helm chart.

FluxCD (Option B) is operationally viable but lacks ArgoCD's Application-level audit log, the multi-source Applications feature (needed to track both Helm chart and values from separate Git repositories), and the diff preview UI that engineers use to verify what a sync will change before approving it. These are not cosmetic features — they are compliance-relevant capabilities.

ArgoCD standalone (Option C) is the right choice because it was already running in this cluster (inside Devtron) and its behavior is understood. The transition is deploying the same ArgoCD version as a standalone Helm release rather than an embedded dependency. The RAM overhead (~256MB) is acceptable — forge (64GB RAM) is available for workloads, and ArgoCD will be scheduled on heart alongside other platform services.

Multi-source Applications are specifically relevant to the Helix Stax deployment model. The Helm chart for each service lives in the `helix-stax-infrastructure` repository. The values file that contains environment-specific configuration (image tags, replica counts, resource limits) should live in a separate GitOps values repository so that CI can update it without modifying the chart source. ArgoCD's multi-source Applications support exactly this pattern. FluxCD requires a Kustomization overlay to approximate it.

---

## Consequences

### Positive

- Pull-based GitOps: no CI pipeline needs `kubectl` access; all cluster changes flow through ArgoCD's reconciliation loop.
- Per-Application sync history records every deployment: who triggered it, what changed, what the previous state was — satisfies SOC 2 CC8.1 change management.
- Drift detection: ArgoCD detects when cluster state diverges from Git state and alerts via Prometheus metrics and the UI.
- Rollback is a UI or CLI action (`argocd app rollback`) pointing to a previous Git commit — no manual `helm rollback` needed.
- RBAC integration with Zitadel OIDC: operators authenticate to ArgoCD using their Zitadel identity; access to individual Applications is role-scoped.
- ApplicationSet controller generates Applications from templates, enabling a single template to produce one Application per service without per-Application YAML.

### Negative

- ArgoCD adds ~256MB of memory to heart's memory footprint. Heart is already at ~71% with GitLab installed.
- ArgoCD's Web UI and API server must be exposed via Kong (ADR-017) to be accessible from outside the cluster.
- Bootstrapping ArgoCD before Kong is deployed requires a temporary NodePort or port-forward — this is a one-time setup cost.
- ArgoCD must be granted a ServiceAccount with cluster-level read/write access to apply Helm releases. This is a broad permission and should be scoped by namespace once service ownership is established.
- SSO configuration with Zitadel requires creating a second OIDC application in Zitadel (alongside the GitLab application from ADR-015).

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Deploy ArgoCD via `argo-cd` Helm chart into `argocd` namespace | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Connect ArgoCD to GitLab `helix-stax-infrastructure` repository (deploy key or PAT) | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Configure Zitadel OIDC application for ArgoCD SSO | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Create ArgoCD Applications for each platform service (CNPG, Valkey, Zitadel, monitoring, etc.) | Wakeem Williams | Phase 3–5 | Platform Rebuild epic |
| Configure ArgoCD ApplicationSet for templated service deployments | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Expose ArgoCD UI via Kong HTTPRoute | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Define GitLab CI step that updates image tag in values file and triggers ArgoCD sync | Wakeem Williams | Phase 4 | Platform Rebuild epic |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| GitLab CI | Builds images, updates values files in Git; does NOT push to cluster directly |
| K3s cluster | ArgoCD deployed in `argocd` namespace; granted cluster-admin ServiceAccount initially |
| Zitadel | New OIDC application created for ArgoCD SSO |
| Kong (ADR-017) | HTTPRoute exposes ArgoCD Web UI at `argocd.helixstax.net` |
| Prometheus | ArgoCD metrics endpoint scraped by cluster Prometheus; sync failure alerts configured |
| All Helm services | Moved from manual `helm install` to ArgoCD Applications referencing GitLab repository |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.12.1.2 | Change management | Every cluster change is a Git commit reviewed by ArgoCD; sync history records what was deployed and when |
| ISO 27001 | A.9.2.3 | Management of privileged access | ArgoCD RBAC (integrated with Zitadel) controls who can approve and trigger Application syncs |
| ISO 27001 | A.12.4.3 | Administrator and operator logs | ArgoCD sync logs record operator identity, sync timestamp, and manifest diff for every deployment |
| SOC 2 | CC8.1 | Change management | ArgoCD Application history provides a complete, tamper-evident record of every infrastructure change |
| SOC 2 | CC6.1 | Logical access controls | OIDC via Zitadel enforces centralized identity; ArgoCD RBAC limits deployment access by role |
| SOC 2 | CC7.1 | Configuration monitoring | ArgoCD drift detection alerts when cluster state diverges from the Git-defined desired state |
| NIST CSF | PR.IP-3 | Configuration change control | All changes flow through Git (review, approve) and ArgoCD (apply, audit) — no out-of-band `kubectl apply` |
| NIST CSF | DE.CM-3 | Monitoring for unauthorized changes | ArgoCD drift detection fires when any resource is modified outside the GitOps process |
| NIST CSF | RS.RP-1 | Response plan execution | ArgoCD rollback (`argocd app rollback`) enables sub-minute restoration to a previous known-good state |
| CIS Controls v8 | 4.1 | Establish and maintain a secure configuration process | ArgoCD enforces that only Git-approved configurations exist in the cluster |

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
