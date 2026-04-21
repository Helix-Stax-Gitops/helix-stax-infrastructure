---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "secrets", "sealed-secrets", "gitops", "security"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST CSF"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-019: Use Sealed Secrets for Git-native secret management in the GitOps pipeline

## TLDR

Deploy Bitnami Sealed Secrets to encrypt Kubernetes secrets before committing them to Git, enabling the GitOps principle of "everything in Git" to extend to secrets without storing plaintext credentials in the repository — with OpenBao deferred until the first compliance client requires centralized secret management.

**Status**: Accepted

**Decision date**: 2026-03-27

**Supersedes**: N/A

**Superseded by**: N/A

---

## Context

The GitOps pipeline (ADR-018) requires that all cluster state live in Git so ArgoCD can apply it deterministically. This creates a conflict: Kubernetes Secrets cannot be stored in Git as plaintext because they are only base64-encoded (not encrypted). Base64 is not encryption. Any person with repository read access can decode a secret in seconds.

The practical consequence is that without a solution, GitOps is incomplete. Either secrets are excluded from Git (breaking the single-source-of-truth principle and requiring manual `kubectl create secret` outside the GitOps flow), or they are stored as plaintext/base64 (violating the security non-negotiable).

The platform needs a solution before any Helm service is deployed via ArgoCD, because every service (CNPG, Zitadel, Valkey, monitoring) requires secrets to start.

**Current state of secret tooling on the platform:**

OpenBao (HashiCorp Vault fork, BSL-free) is on the roadmap as the long-term secrets management solution. It was planned for deployment alongside External Secrets Operator (ESO) to provide dynamic secret generation, lease-based access, and centralized secret rotation. However, OpenBao has not been deployed. It requires its own high-availability setup, auto-unseal configuration (ADR-006 covers OpenBao Transit as an unseal mechanism for another Vault instance), and initial seeding — significant operational overhead before the first workload can be deployed.

The immediate need is a solution that:
1. Allows secrets to be committed to Git in encrypted form.
2. Works without a running secret store (no circular dependency: "can't deploy the secret store until secrets work").
3. Is simple enough that the first cluster services can be deployed within hours, not days.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Manual kubectl (no Git storage) | Create secrets manually with `kubectl create secret`; do NOT store in Git | Zero tooling overhead; works immediately | Secrets not in Git — GitOps is broken; secrets lost on cluster rebuild; no audit trail for secret values; contradicts ADR-018 | Negative: no traceability for secret creation; violates SOC 2 CC6.1 (no record of who created which secret); secret loss on cluster rebuild is a DR risk |
| **Option B**: OpenBao + External Secrets Operator | Deploy OpenBao as the secret store; ESO syncs secrets into K8s Secrets on demand | Dynamic secrets; centralized rotation; lease-based access; supports HIPAA/CMMC requirements | OpenBao requires its own HA setup before it can manage secrets for other services — circular dependency; 2-4 days of setup before first workload; overkill for current single-operator team | Positive: strongest compliance posture (dynamic secrets, audit log per access, centralized rotation); disproportionate complexity for Phase 3 |
| **Option C**: External Secrets Operator + Cloudflare Secrets Store | ESO reads secrets from Cloudflare Secrets Store; syncs into K8s Secrets | Uses existing Cloudflare infrastructure; no new secret store to operate | Cloudflare Secrets Store is an edge product designed for Workers, not for K8s cluster secrets; latency on every secret sync; Cloudflare API dependency for cluster health | Negative: creates a runtime dependency between cluster operation and Cloudflare API availability; violates the principle of minimal external dependencies for core cluster health |
| **Option D**: Sealed Secrets | `kubeseal` encrypts K8s Secrets with the cluster's public key; encrypted SealedSecret objects are safe to commit to Git; the in-cluster controller decrypts them at apply time | Simple; Git-native; no external dependency; no circular bootstrap problem; works offline; small resource footprint; web UI available (Kubeseal Web) | Encrypted to a specific cluster key — SealedSecrets must be re-sealed if the cluster key changes (e.g., full cluster rebuild); no dynamic secrets or lease-based access; not suitable for HIPAA/CMMC requirements without ESO overlay | Positive: secrets in Git with encryption satisfies SOC 2 CC6.7 (credentials encrypted at rest); Git history tracks when secrets were created or changed; aligns with GitOps audit requirements |

---

## Decision

We will deploy Bitnami Sealed Secrets (the `sealed-secrets` Helm chart) as the mechanism for storing encrypted Kubernetes Secrets in Git. All secrets required by ArgoCD-managed Applications will be committed as SealedSecret manifests. OpenBao will be deployed when the first compliance client (HIPAA, CMMC, or SOC 2 audit) requires centralized secret management.

---

## Rationale

Manual kubectl (Option A) breaks GitOps. It is not a viable option for a platform where ArgoCD is the single deployment mechanism.

OpenBao + ESO (Option B) is the right long-term answer but the wrong answer right now. Deploying OpenBao requires storage, HA configuration, and a multi-step initialization before it can serve secrets. The Helix Stax cluster has zero workloads running. Bootstrapping OpenBao before deploying CNPG, Zitadel, and Valkey adds 2-4 days to Phase 3 for zero near-term compliance benefit — there are no auditors reviewing the platform today. OpenBao will be re-evaluated when the first compliance client is signed.

Cloudflare Secrets Store (Option C) introduces a runtime dependency between cluster health and Cloudflare API availability. If the Cloudflare API has a 5-minute outage, K8s pod restarts that require secrets would fail. Platform availability cannot depend on a third-party API for basic secret resolution.

Sealed Secrets (Option D) solves the immediate problem with zero circular dependencies. The controller deploys first, generates a keypair, and from that point `kubeseal` can encrypt any secret using the cluster's public key. The encrypted SealedSecret manifest is committed to Git. ArgoCD applies it. The controller decrypts it into a standard K8s Secret. The entire flow is Git-native and requires no external services at runtime.

The key limitation — SealedSecrets are encrypted to the cluster's public key and must be re-sealed after a cluster key rotation — is manageable. The controller's keypair is backed up as part of the cluster backup procedure. Key rotation is a scheduled operational event, not an emergency procedure.

---

## Consequences

### Positive

- All secrets live in Git in encrypted form — GitOps is complete, no manual out-of-band secret creation.
- No external runtime dependency: secret decryption happens inside the cluster with no network call required.
- Git history provides a complete timeline of when each secret was created or rotated (the SealedSecret manifest changes, the plaintext does not appear).
- `kubeseal` encrypts to the specific namespace and name of the target Secret by default — a SealedSecret for `zitadel-db-credentials` in the `identity` namespace cannot be decrypted by the controller into any other namespace or name. This prevents secret injection attacks.
- Kubeseal Web provides a browser-based UI for operators who prefer not to use the CLI.
- Small resource footprint: the controller uses ~64MB RAM at idle.

### Negative

- SealedSecrets are encrypted to the cluster's public key. A full cluster teardown and rebuild requires re-sealing all secrets with the new cluster's key unless the keypair is backed up and restored before the controller starts.
- No dynamic secrets or lease-based access — every credential is long-lived. Rotation is manual: update the plaintext secret locally, `kubeseal` it, commit, ArgoCD applies the updated SealedSecret.
- The controller's private key is the single point of compromise — if the key is extracted from the cluster, all SealedSecrets in the Git repository can be decrypted. The controller pod's ServiceAccount must be hardened.
- Not suitable for compliance requirements (HIPAA, CMMC) that mandate dynamic credentials or centralized secret rotation with access logging. OpenBao must be deployed before onboarding any such client.

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Deploy Sealed Secrets controller via `sealed-secrets` Helm chart | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Export and back up the controller's keypair to encrypted offline storage | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Create SealedSecret manifests for all Phase 3 services (CNPG admin password, Zitadel master key, Valkey auth token, etc.) | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Document `kubeseal` workflow in SOP: create → seal → commit → ArgoCD applies | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Add Sealed Secrets controller private key backup to Velero backup scope | Wakeem Williams | Phase 5 | Platform Rebuild epic |
| Re-evaluate OpenBao deployment timeline when first compliance client is signed | Wakeem Williams | On client signature | Platform Rebuild epic |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| Git repository (`helix-stax-infrastructure`) | SealedSecret manifests committed alongside Helm values files; no plaintext secrets ever committed |
| ArgoCD (ADR-018) | Applies SealedSecret manifests; the Sealed Secrets controller handles decryption automatically |
| All Helm services | Secrets provisioned as SealedSecrets in Git rather than `kubectl create secret` commands |
| Backup/DR | Controller keypair must be included in cluster backup; without it, SealedSecrets in Git are undecryptable on a new cluster |
| OpenBao (future) | When deployed, OpenBao + ESO will supersede Sealed Secrets for services requiring dynamic credentials; Sealed Secrets retained for services where static credentials are acceptable |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.10.1.1 | Policy on the use of cryptographic controls | SealedSecrets uses RSA-4096 + AES-256-GCM encryption; cryptographic algorithm is documented and auditable |
| ISO 27001 | A.10.1.2 | Key management | Controller keypair generated on cluster init; backup procedure documented; rotation schedule defined |
| ISO 27001 | A.9.2.4 | Management of secret authentication information of users | All service credentials encrypted before storage; no plaintext credentials in Git |
| ISO 27001 | A.9.4.3 | Password management system | SealedSecret namespace/name binding prevents credential cross-use between services |
| SOC 2 | CC6.7 | Restriction of access to encryption keys | Sealed Secrets controller keypair access limited to the controller ServiceAccount; no operator has direct key access |
| SOC 2 | CC6.1 | Logical access controls | Secret creation requires `kubeseal` CLI access (operator workstation) and Git commit access — two-factor authorization |
| SOC 2 | CC8.1 | Change management | Git history records every secret creation and rotation event as a commit |
| NIST CSF | PR.DS-1 | Data-at-rest protection | All secrets in Git are encrypted with RSA-4096; plaintext is never written to disk outside the cluster |
| NIST CSF | PR.DS-2 | Data-in-transit protection | Sealed Secrets controller uses the K8s API over TLS; no secret material transits unencrypted |
| NIST CSF | PR.AC-4 | Access permissions management | SealedSecret namespace/name binding enforces least-privilege: a secret for service A cannot be applied to service B |
| CIS Controls v8 | 3.11 | Encrypt sensitive data at rest | All credentials encrypted at rest in Git repository using industry-standard asymmetric + symmetric encryption |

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
