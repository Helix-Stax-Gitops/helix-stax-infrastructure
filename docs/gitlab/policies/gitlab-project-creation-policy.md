---
policy: Platform Project Creation Policy
policy_id: POL-004
version: 1.0
effective_date: 2026-03-27
last_updated: 2026-03-27
next_review: 2027-03-27
author: Wakeem Williams
classification: Internal
status: Approved
---

# Platform Project Creation Policy — POL-004

## TLDR

Platform Project Creation Policy (POL-004) governs how all new projects are created on the Helix Stax GitLab platform — covering naming, required files, branch protection, group placement, labels, merge request approvals, and project descriptions. Required by ISO 27001 A.8.9, SOC 2 CC8.1, and NIST CSF PR.DS-01. Approved by Wakeem Williams.

---

## Policy Header

### Metadata

```
policy: Platform Project Creation Policy
policy_id: POL-004
version: 1.0
effective_date: 2026-03-27
last_updated: 2026-03-27
next_review: 2027-03-27
author: Wakeem Williams
classification: Internal
status: Approved
```

### Scope & Applicability

**This policy applies to:**
- [x] All Helix Stax employees
- [x] All contractors and vendors
- [x] All systems within scope: Helix Stax GitLab platform (gitlab.helixstax.net) — all projects created within the platform's group hierarchy
- [x] All data classifications: Public / Internal / Confidential / Sensitive

**Exempt from this policy:**
- Temporary scratch projects created under a personal namespace for local testing (must not be used for production work and must be deleted within 30 days)
- GitLab-internal system projects that cannot be modified (e.g., `.gitlab` snippet projects auto-created by the platform)

---

## Policy Purpose & Authority

### Purpose Statement

Every project created on the Helix Stax platform is part of a compliance-grade technical environment. Projects that lack consistent naming, required files, branch protections, and proper group placement create audit gaps, make onboarding harder, and introduce change management risk.

This policy sets a minimum bar for all new projects before they can be used for production or client work. It is not bureaucracy — it is the difference between a codebase that survives a team change and one that does not. A project without a README, a protected main branch, and a defined type label is a liability, not an asset.

### Compliance Drivers

This policy is required by:

| Framework | Control ID | Requirement |
|-----------|-----------|-------------|
| ISO 27001 | A.8.9 | Configuration management — systems and assets must be configured, documented, and controlled in a consistent manner |
| SOC 2 | CC8.1 | Change management — changes to infrastructure and software are authorised, documented, tested, approved, and monitored |
| NIST CSF | PR.DS-01 | Data-at-rest is protected — codebases containing sensitive data must have access and change controls |

### Policy Authority

| Role | Name | Approval Date | Signature |
|------|------|---------------|-----------|
| **Approved By** | Wakeem Williams | 2026-03-27 | — |
| **Policy Owner** | Wakeem Williams | 2026-03-27 | — |
| **Compliance Lead** | Wakeem Williams | 2026-03-27 | — |
| **CEO** | Wakeem Williams | 2026-03-27 | — |

---

## Policy Principles & Requirements

### Core Principles

**Principle 1**: Every project must be discoverable — the name, description, group placement, and labels must make its purpose and status clear without reading the code.

**Principle 2**: Every project must be protected by default — the main branch is protected from the moment the project is created.

**Principle 3**: Every project must have the minimum documentation and CI/CD structure required for another team member to pick up and operate it without tribal knowledge.

---

## Detailed Policy Requirements

### Requirement 1: Naming Convention

**Requirement Statement**: All project names must use lowercase letters and hyphens only. No spaces, underscores, CamelCase, or abbreviations that are not universally understood. Names must describe what the project does, not which team owns it.

**Rationale**: Inconsistent naming makes projects hard to find, breaks automation that relies on predictable slug patterns, and creates confusion about scope. A name like `helix-stax-infra` is immediately understood; `HxInfraNew_v3` is not.

**Scope**: All projects in the Helix Stax GitLab group hierarchy.

**Implementation Guidance**:
- [x] Use lowercase letters and hyphens: `helix-stax-infrastructure`, `client-acme-crm`
- [x] Describe what the project contains, not who built it: `zitadel-helm-chart` not `devsec-team-project`
- [x] Keep names under 50 characters
- [x] Do not include version numbers in the project name — use tags and releases for versioning
- [x] For client projects, prefix with the client slug: `client-{slug}-{description}` (e.g., `client-acme-erp-migration`)

**Naming Examples**:

| Good | Bad | Why |
|------|-----|-----|
| `helix-stax-infrastructure` | `HelixStaxInfra` | No CamelCase |
| `client-acme-crm-integration` | `acme_crm_v2` | No underscores or version numbers in name |
| `n8n-workflow-library` | `workflows` | Too vague |
| `grafana-dashboards` | `Grafana Dashboards` | No spaces |

**Compliance Evidence**: Automated lint of project names via GitLab API quarterly audit. Violations flagged to project maintainer.

**Responsible Party**: Project creator. Platform Admin verifies during quarterly audit.

---

### Requirement 2: Required Files

**Requirement Statement**: Every project must contain the following three files before it is used for production or client work: `README.md`, `.gitlab-ci.yml`, and `.gitignore`.

**Rationale**: A project without a README cannot be onboarded by a new team member or auditor. A project without a `.gitlab-ci.yml` has no defined pipeline behaviour, making CI/CD enforcement impossible. A project without a `.gitignore` is likely to accumulate secrets, build artifacts, and OS files in version control.

**Scope**: All projects used for production or client work. Scratch projects in personal namespaces are exempt but must be converted before promoting to a group.

**File Requirements**:

| File | Minimum Content |
|------|----------------|
| `README.md` | Project name, one-sentence description, setup instructions, link to relevant runbook or SOP |
| `.gitlab-ci.yml` | At minimum, a defined pipeline (even a placeholder `stages:` block with a `lint` or `test` job) |
| `.gitignore` | Language-appropriate template from [gitignore.io](https://gitignore.io) or GitLab's built-in template |

**Implementation Guidance**:
- [x] Use GitLab's project initialisation template — it creates all three files on project creation
- [x] If creating a project from an existing repository, add the three files before the first push to the platform
- [x] `README.md` must be updated to reflect the project's actual content — a blank or template README does not satisfy this requirement

**Compliance Evidence**: Automated check via GitLab API — projects missing required files are flagged quarterly. A project with a default-template README that has not been updated is treated the same as a missing README.

**Responsible Party**: Project creator and designated maintainer.

---

### Requirement 3: Default Branch Configuration

**Requirement Statement**: The default branch must be named `main`. It must be protected with the following rules: direct pushes are prohibited; merges require at least one approval from a Maintainer or Owner; and force pushes are disabled.

**Rationale**: An unprotected default branch allows any Developer to push directly to production-equivalent code without review. This is the single highest-risk change management failure in a GitLab environment. Branch protection is non-negotiable for any project containing production configuration, application code, or infrastructure definitions.

**Scope**: All projects in the Helix Stax group hierarchy.

**Required Branch Protection Settings**:

| Setting | Required Value |
|---------|---------------|
| Branch name | `main` |
| Allowed to merge | Maintainers and Owners only |
| Allowed to push | No one (all changes via merge request) |
| Allow force push | Disabled |
| Code owner approval | Enabled where CODEOWNERS file exists |

**Implementation Guidance**:
- [x] Set the default branch to `main` at project creation: Settings > Repository > Default branch
- [x] Configure branch protection immediately after project creation: Settings > Repository > Protected branches
- [x] If migrating a project with a `master` branch, rename to `main` and update all pipeline references before applying protection rules

**Compliance Evidence**: Automated GitLab API check — projects with an unprotected default branch are flagged as a HIGH severity finding in the quarterly audit.

**Responsible Party**: Project creator. Platform Admin verifies and may apply protection rules directly if not configured within 5 business days of project creation.

---

### Requirement 4: Group Placement

**Requirement Statement**: All projects must be created within the appropriate GitLab group. Personal namespace projects must not be used for production or client work.

**Rationale**: Projects in personal namespaces are not visible to the team, cannot be transferred to a new maintainer without manual intervention, and fall outside the platform's access control and audit coverage. A project that lives in a personal namespace is invisible to compliance reviews.

**Scope**: All projects used for production, client, or shared platform work.

**Group Structure**:

| Group | Path | Use For |
|-------|------|---------|
| Helix Stax Platform (internal) | `helix-stax/` | Internal platform infrastructure, tooling, and configuration |
| Client Work | `clients/` | Client-specific projects. Use a sub-group per client: `clients/{client-slug}/` |
| Shared Libraries | `shared/` | Reusable libraries, Helm charts, scripts, and templates used across multiple projects |

**Implementation Guidance**:
- [x] Identify the correct group before creating the project — do not create in a personal namespace with the intention of transferring later
- [x] For a new client engagement, create a sub-group under `clients/` before creating any client projects: `clients/{client-slug}/`
- [x] Shared utilities, Helm charts, and CI/CD templates belong in `shared/`, not in a specific service's project

**Compliance Evidence**: Quarterly audit of projects in personal namespaces that appear to contain production or client work. Any such project is flagged for transfer.

**Responsible Party**: Project creator. Platform Admin reviews and may initiate forced transfer for personal-namespace violations.

---

### Requirement 5: Project Labels

**Requirement Statement**: Every project must have at least one `type` label and one `status` label applied before the project is used for production or client work.

**Rationale**: Labels are the primary mechanism for filtering and reporting across the platform. A project without type and status labels cannot be included in automated compliance reports or portfolio views. This is the lowest-effort way to make the project discoverable and auditable.

**Scope**: All projects in the Helix Stax group hierarchy.

**Required Label Sets**:

**Type labels** (apply one):

| Label | Use For |
|-------|---------|
| `type::infra` | Infrastructure definitions (Helm, OpenTofu, Ansible, Kubernetes manifests) |
| `type::app` | Application code (services, APIs, frontends, backend services) |
| `type::library` | Reusable libraries, SDKs, shared modules |
| `type::config` | Configuration-only repositories (environment configs, secrets templates, policy files) |
| `type::docs` | Documentation-only repositories (runbooks, SOPs, knowledge bases) |

**Status labels** (apply one):

| Label | Use For |
|-------|---------|
| `status::active` | Project is in active development or production use |
| `status::maintenance` | Project is stable and receives only security patches or minor bug fixes |
| `status::archived` | Project is no longer maintained. Archive the project in GitLab settings as well. |

**Implementation Guidance**:
- [x] Apply labels at project creation via the GitLab Labels settings, or apply them to the default README issue if using issue-based workflows
- [x] Group-level labels for `type::*` and `status::*` are pre-configured at the group level — do not create project-level duplicates
- [x] Update the `status` label when the project lifecycle changes — a project that has been in `status::active` for 12 months with no commits should be reviewed and potentially moved to `status::maintenance` or `status::archived`

**Compliance Evidence**: Quarterly label audit via GitLab API. Projects missing required labels are flagged.

**Responsible Party**: Project creator and designated maintainer.

---

### Requirement 6: Merge Request Approvals

**Requirement Statement**: All projects must require at least one merge request approval before a merge to the default branch is permitted.

**Rationale**: Unapproved merges to the default branch bypass peer review. This is a change management control gap and a direct audit finding under SOC 2 CC8.1. One approval is the minimum — projects containing sensitive configuration, secrets templates, or client data may require two approvals at the maintainer's discretion.

**Scope**: All projects in the Helix Stax group hierarchy.

**Required Settings**:

| Setting | Required Value |
|---------|---------------|
| Minimum approvals before merge | 1 (minimum — may be increased per project) |
| Reset approvals on new commits | Enabled |
| Require approval from code owners | Enabled where CODEOWNERS file exists |
| Allow merge request authors to approve their own merge requests | Disabled |

**Implementation Guidance**:
- [x] Configure merge request approvals at project creation: Settings > Merge requests > Approvals
- [x] Set "Minimum number of approvals" to 1
- [x] Enable "Reset approvals on new commits"
- [x] Disable "Allow committers to approve merge requests"
- [x] For projects with a `CODEOWNERS` file, enable "Require approval from code owners"

**Compliance Evidence**: Automated check via GitLab API — projects with zero required approvals are flagged as HIGH severity in the quarterly audit.

**Responsible Party**: Project creator. Platform Admin may apply settings directly for non-compliant projects.

---

### Requirement 7: Project Description

**Requirement Statement**: Every project must have a non-empty project description that states the project's purpose in one or two sentences.

**Rationale**: The project description is the first thing a reviewer, auditor, or new team member sees. An empty description is a signal that the project was created without intention. A one-sentence description costs 30 seconds to write and saves hours of inference later.

**Scope**: All projects in the Helix Stax group hierarchy.

**Implementation Guidance**:
- [x] Set the project description at creation: the "Description" field on the new project form
- [x] Write in plain language — what does this project contain and what is it for?
- [x] Descriptions do not need to be exhaustive — the README handles depth; the description handles discoverability
- [x] Example: "Helm chart for deploying Zitadel on the Helix Stax K3s cluster."

**Compliance Evidence**: Quarterly API audit for projects with empty or single-word descriptions.

**Responsible Party**: Project creator.

---

## Roles & Responsibilities

### Role Definitions

| Role | Responsibilities | Accountable For |
|------|------------------|-----------------|
| **Policy Owner** | Maintain this policy, respond to policy questions, approve exceptions | Policy accuracy, annual review |
| **Platform Admin** | Run quarterly compliance audits, apply protective controls to non-compliant projects, notify violating users | Audit cadence, remediation tracking |
| **Compliance Lead** | Verify audit completion, track findings to closure | Compliance status, audit readiness |
| **Project Creator** | Comply with all requirements at time of project creation | Initial configuration of naming, required files, branch protection, group placement, labels, approvals, and description |
| **Project Maintainer** | Maintain compliance over the project lifecycle — update labels as status changes, keep README current | Ongoing project compliance |
| **All Developers** | Follow the merge request workflow — no direct pushes to main, no self-approvals | Change management compliance |

---

## Exceptions & Waivers

### Exception Process

**Exceptions to this policy may be granted ONLY under these conditions:**

1. **Exception request submitted** to the Policy Owner with a written business justification
2. **Risk assessment completed** identifying the compliance impact of the exception
3. **Mitigation controls defined** — for example, if branch protection cannot be applied immediately, a compensating manual review process must be documented
4. **Approval by** Wakeem Williams
5. **Documented in** exception register with an expiration date (maximum 12 months)
6. **Re-approval required** before expiration

**Exception register location**: `docs/policies/exception-register.md`

**Note**: Branch protection exceptions will not be granted for projects containing production configuration, secrets templates, or client data. These are non-negotiable.

---

## Policy Violation & Enforcement

### Violation Reporting

**Policy violations must be reported to:**

- **Platform Admin / Policy Owner**: admin@helixstax.com (all violations)

### Consequences of Violation

| Violation Type | First Occurrence | Second Occurrence | Third Occurrence |
|---------------|-----------------|------------------|------------------|
| Missing required files (README, .gitlab-ci.yml, .gitignore) | Notification + 5-business-day deadline to comply | Project visibility reduced to Private + written notice | Project archived pending remediation |
| Unprotected default branch | Notification + 24-hour deadline; Platform Admin applies protection if unresolved | Written warning | Escalation to HR policy |
| Project in personal namespace used for production/client work | Notification + 5-business-day deadline to transfer to correct group | Forced transfer by Platform Admin | Disciplinary review |
| Missing labels or description | Notification + 5-business-day deadline | Written notice | Project visibility reduced to Private |
| Missing merge request approvals requirement | Platform Admin applies setting immediately + notification to maintainer | Written warning | Escalation to HR policy |

---

## Implementation & Monitoring

### Control Implementation

| Control | Implementation Method | Responsibility | Timeline |
|---------|----------------------|-----------------|----------|
| Naming convention compliance | Manual audit via GitLab API listing | Platform Admin | Quarterly |
| Required files check | GitLab API: check repository tree for README.md, .gitlab-ci.yml, .gitignore | Platform Admin | Quarterly |
| Branch protection check | GitLab API: check protected branches endpoint per project | Platform Admin | Quarterly |
| Group placement audit | GitLab API: enumerate projects in personal namespaces | Platform Admin | Quarterly |
| Label compliance check | GitLab API: check project labels against required set | Platform Admin | Quarterly |
| Merge approval settings check | GitLab API: check approval rules per project | Platform Admin | Quarterly |
| Description presence check | GitLab API: check project description field | Platform Admin | Quarterly |

### Monitoring & Compliance Verification

**How compliance is monitored:**

- [x] **Manual audit**: Every quarter (January, April, July, October). Platform Admin runs API-based checks across all projects.
- [ ] **Automated detection**: GitLab API-based compliance script under development for Q4 2026. Will produce a compliance report per project.
- [x] **User certification**: Not required. Audit-based verification is sufficient.
- [x] **Third-party validation**: Covered under annual SOC 2 audit — change management evidence collection.

### Key Control Indicators (KCIs)

| Indicator | Target | Frequency | Owner | Current Status |
|-----------|--------|-----------|-------|----------------|
| % projects with compliant naming | 100% | Quarterly | Platform Admin | Pending first audit |
| % projects with all 3 required files | 100% | Quarterly | Platform Admin | Pending first audit |
| % projects with protected default branch | 100% | Quarterly | Platform Admin | Pending first audit |
| % projects with correct group placement | 100% | Quarterly | Platform Admin | Pending first audit |
| % projects with required labels applied | 100% | Quarterly | Platform Admin | Pending first audit |
| % projects with merge approval requirement | 100% | Quarterly | Platform Admin | Pending first audit |
| % projects with non-empty description | 100% | Quarterly | Platform Admin | Pending first audit |
| Unprotected main branch findings | 0 | Quarterly | Platform Admin | Pending first audit |

---

## Policy Training & Awareness

### Training Requirements

**All users must:**

- [x] Be notified of this policy when their account is created
- [x] Acknowledge understanding as part of platform onboarding
- [x] Be notified of any material changes to this policy

**Project creators must additionally:**

- [x] Review this policy before creating any project in the Helix Stax group hierarchy
- [x] Use the approved project creation checklist (see Appendix A) before pushing any code

**Training provided by**: Platform Admin via onboarding documentation and platform announcement
**Completion tracking**: GitLab onboarding checklist issue per new user

---

## Policy Review & Updates

### Review Schedule

- [x] **Annual review** by 2027-03-27
- [x] **Triggered review** if: a compliance incident occurs related to project configuration, GitLab releases changes to branch protection or merge request approval APIs, or the platform's group structure changes
- [x] **Sunset date**: This policy is valid until 2027-03-27, at which point it must be re-approved or superseded

### Change Management

If this policy requires updates:

1. **Change request** submitted to Wakeem Williams
2. **Impact assessment** conducted — does the change affect active projects already in compliance?
3. **Stakeholder review** — Policy Owner; legal if scope changes significantly
4. **Approval** by Wakeem Williams
5. **Version increment** and effective date updated in metadata block
6. **Notification** sent to all platform users with a summary of what changed and whether existing projects are affected

---

## Related Policies & Documents

**Related policies**:
- [gitlab-member-guidelines.md](gitlab-member-guidelines.md) — Role assignment and access control
- [gitlab-profile-image-policy.md](gitlab-profile-image-policy.md) — POL-003, profile image requirements
- [gitlab-terms-and-privacy.md](gitlab-terms-and-privacy.md) — Platform terms of use

**Supporting procedures/runbooks**:
- `docs/runbooks/ops/gitlab-quarterly-access-review.md` — Quarterly audit procedure (to be created)
- `docs/runbooks/ops/gitlab-project-onboarding.md` — Step-by-step new project setup (to be created)

**Standards/frameworks referenced**:
- [ISO 27001:2022 Annex A](https://www.iso.org/standard/82875.html)
- [NIST CSF 2.0 PR.DS](https://www.nist.gov/cyberframework)
- [SOC 2 Trust Services Criteria CC8](https://www.aicpa.org/resources/article/soc-2-trust-services-criteria)

---

## Compliance Mapping

### Framework Mapping

| Framework | Controls Satisfied | Evidence |
|-----------|-------------------|----------|
| ISO 27001 | A.8.9 (Configuration management) | Policy document + quarterly audit reports |
| SOC 2 Type II | CC8.1 (Change management) | Policy document + merge request audit trail |
| NIST CSF 2.0 | PR.DS-01 (Data-at-rest protection) | Policy document + branch protection configuration evidence |

---

## Appendix A: New Project Creation Checklist

Use this checklist every time you create a new project on the Helix Stax platform.

- [ ] Name uses lowercase letters and hyphens only, describes the project's purpose
- [ ] Name is under 50 characters
- [ ] Project created in the correct group (`helix-stax/`, `clients/{slug}/`, or `shared/`) — not a personal namespace
- [ ] Project description written (one or two plain-language sentences)
- [ ] `README.md` created and updated with: project name, purpose, setup instructions, and runbook/SOP link
- [ ] `.gitlab-ci.yml` created with at minimum a defined pipeline structure
- [ ] `.gitignore` created using language-appropriate template
- [ ] Default branch set to `main`
- [ ] Branch protection applied: merge = Maintainers/Owners only; push = no one; force push = disabled
- [ ] Merge request approvals configured: minimum 1 approval; reset on new commits; authors cannot approve their own MRs
- [ ] `type::*` label applied (infra / app / library / config / docs)
- [ ] `status::active` label applied

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Stax Scribe (Documentation) |
| **Policy ID** | POL-004 |
| **Version** | 1.0 |
| **Effective Date** | 2026-03-27 |
| **Next Review** | 2027-03-27 |
| **Classification** | Internal |
