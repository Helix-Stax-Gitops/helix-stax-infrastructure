---
template: compliance-policy-document
category: compliance
task_type: policy
clickup_list: "05 Compliance Program"
auto_tags: ["policy", "compliance", "security", "access-control"]
required_fields: ["TLDR", "Policy Metadata", "Scope", "Requirements", "Roles", "Exceptions", "Enforcement", "Monitoring"]
classification: internal
compliance_frameworks: ["SOC 2", "ISO 27001", "NIST CSF", "NIST 800-53", "HIPAA", "PCI DSS", "CIS v8", "CMMC 2.0", "FedRAMP", "StateRAMP", "CJIS", "ITAR", "GDPR", "CCPA/CPRA", "TX-RAMP", "IL-RAMP"]
review_cycle: quarterly
author: "Wakeem Williams"
version: 2.0
---

# Platform Access Control Policy

## TLDR

Platform Access Control Policy governs all logical access to the Helix Stax GitLab platform -- user accounts, service accounts, client access, third-party access, and emergency access. Required by SOC 2, ISO 27001, NIST CSF 2.0, NIST 800-53, HIPAA, PCI DSS 4.0, CIS v8, CMMC 2.0, FedRAMP, StateRAMP, CJIS, ITAR, GDPR, and CCPA/CPRA. Approved by Wakeem Williams, Platform Administrator and CEO.

---

## Policy Header

### Metadata

```
---
policy: Platform Access Control Policy
policy_id: POL-001
version: 2.0
effective_date: 2026-03-27
last_updated: 2026-03-27
next_review: 2026-06-27
author: Wakeem Williams
classification: Internal
status: Approved
---
```

### Scope and Applicability

**This policy applies to:**
- [x] All Helix Stax employees
- [x] All contractors and vendors
- [x] All systems within scope: GitLab platform (all groups, projects, CI/CD pipelines, container registry, and package registry)
- [x] All data classifications: Public / Internal / Confidential / Sensitive

**Exempt from this policy**: None. All access to the Helix Stax GitLab platform falls within scope regardless of the accessor's role, location, or engagement type.

---

## Policy Purpose and Authority

### Purpose Statement

Helix Stax provides compliance-focused IT consulting. Every access decision on this platform is a compliance decision. This policy exists to ensure that access to the GitLab platform is granted, reviewed, modified, and revoked through a controlled process that satisfies our obligations across 16 compliance frameworks simultaneously.

The policy enforces three controls: who can access what, under what conditions, and for how long. It covers the full access lifecycle from onboarding through offboarding, including emergency scenarios, and defines the audit evidence required to prove compliance to any framework auditor.

### Compliance Drivers

This policy is required by:

| Framework | Control ID | Requirement |
|-----------|-----------|-------------|
| SOC 2 Type II | CC6.1, CC6.2, CC6.3, CC6.6, CC6.7, CC6.8, CC7.1, CC7.2 | Logical access controls, credential management, access authorization, monitoring |
| ISO 27001:2022 | A.5.10, A.5.15, A.5.16, A.5.17, A.5.18, A.8.2, A.8.3, A.8.5 | Access control, identity management, authentication, privileged access |
| NIST CSF 2.0 | PR.AA-01 through PR.AA-06 | Identity management, authentication, access permissions |
| NIST 800-53 Rev 5 | AC-2, AC-3, AC-5, AC-6, AC-7, AU-2, AU-6, AU-11, IA-2, IA-5, PS-4, PS-5 | Account management, access enforcement, separation of duties, least privilege, audit |
| HIPAA | 164.308(a)(3-5), 164.312(a-d), 164.314(a)(1) | Workforce security, access controls, audit controls, authentication, BAA |
| PCI DSS 4.0 | 7.1, 7.2, 7.3, 8.1, 8.2, 8.3, 8.6 | Access restriction, user identification, authentication, system account management |
| CIS Controls v8 | 5.1-5.6, 6.1-6.8 | Account inventory, access processes, MFA, centralized management, RBAC |
| CMMC 2.0 | AC.L1/L2, IA.L1/L2 (17 practices) | Access control and identification/authentication for CUI protection |
| FedRAMP (Moderate/High) | AC-2, AC-3, AC-5, AC-6, AC-7, IA-2, IA-5, AU-2, AU-6, AU-11, PS-4, PS-5 | Same NIST 800-53 controls at Moderate and High baselines with FedRAMP-specific parameters |
| StateRAMP | Same as FedRAMP Moderate | State/local government cloud security using FedRAMP control baselines |
| CJIS Security Policy | 5.4, 5.5, 5.6 | Access control, account management, identification and authentication for criminal justice information |
| ITAR | 22 CFR 120-130 | US persons access restriction; foreign national prohibition for defense articles and technical data |
| GDPR | Articles 5, 25, 32, 33 | Data minimization, privacy by design, security of processing, breach notification |
| CCPA/CPRA | Sec. 1798.100, 1798.105, 1798.150 | Right to know, right to deletion, reasonable security measures |
| TX-RAMP | Level 2 | Texas Risk and Authorization Management Program -- state cloud security baseline |
| IL-RAMP | Moderate | Illinois Risk and Authorization Management Program -- state cloud security baseline |

### Policy Authority

| Role | Name | Approval Date | Signature |
|------|------|---------------|-----------|
| **Approved By** | Wakeem Williams | 2026-03-27 | /s/ Wakeem Williams |
| **Policy Owner** | Wakeem Williams | 2026-03-27 | /s/ Wakeem Williams |
| **Compliance Lead** | Wakeem Williams | 2026-03-27 | /s/ Wakeem Williams |
| **CEO** | Wakeem Williams | 2026-03-27 | /s/ Wakeem Williams |

---

## Policy Principles and Requirements

### Core Principles

**Principle 1**: Least privilege is the default. Every access grant uses the minimum role, minimum scope, and minimum duration required for the specific task. Elevating access is easy. Undoing damage from over-privileged access is not.

**Principle 2**: Every access grant has a paper trail. No member is added to any group or project without a linked access request issue. The issue is the audit artifact.

**Principle 3**: Tenant isolation is non-negotiable. All client users are flagged as External Users. No client can discover, view, or access another client's work under any circumstances.

---

## Definitions and Glossary

| Term | Definition |
|------|-----------|
| **Access Grant** | A specific combination of identity + role + scope + duration assigned to a user or service account on the GitLab platform. |
| **BAA** | Business Associate Agreement -- a HIPAA-required contract between a covered entity and a business associate that establishes permitted uses and disclosures of PHI. |
| **Break Glass** | Emergency procedure for obtaining elevated access when normal approval channels are unavailable. All break glass events are audited. |
| **CDE** | Cardholder Data Environment -- systems that store, process, or transmit payment card data, subject to PCI DSS. |
| **CJI** | Criminal Justice Information -- data subject to CJIS Security Policy, including criminal history records, biometric data, and identity history. |
| **Client** | An external organization engaged under a consulting contract. All client users are flagged as External Users. |
| **CUI** | Controlled Unclassified Information -- information requiring protection under NIST 800-171 and CMMC, typically for DoD contracts. |
| **ePHI** | Electronic Protected Health Information -- individually identifiable health information transmitted or maintained electronically, protected under HIPAA. |
| **External User** | A GitLab flag that restricts visibility to only projects and groups where the user is an explicit member. Prevents cross-tenant data leakage. |
| **Group** | A GitLab organizational unit containing one or more projects. Used for client isolation and team structure. |
| **ITAR-Controlled Data** | Technical data or defense articles subject to the International Traffic in Arms Regulations (22 CFR 120-130). Access restricted to US persons only. |
| **MFA** | Multi-Factor Authentication -- a second verification factor (TOTP, WebAuthn, or FIDO2) required in addition to the primary password. |
| **PAT** | Personal Access Token -- a user-scoped API credential. Must not be used for automation; use Group or Project tokens instead. |
| **PHI** | Protected Health Information -- any individually identifiable health information held or transmitted by a covered entity or business associate. |
| **PII** | Personally Identifiable Information -- data that can identify an individual, directly or indirectly. Subject to GDPR, CCPA/CPRA, and state privacy laws. |
| **Platform Administrator** | An individual holding the Owner role with explicit authority to manage platform-wide settings. Maximum 2 at any time. |
| **Privilege** | A specific permission or capability granted to a user through their assigned role. |
| **Project** | A GitLab repository with its associated CI/CD, issues, and settings. The smallest scope for access grants. |
| **Role** | A named set of permissions (Guest, Reporter, Developer, Maintainer, Owner) assigned to a user within a project or group. |
| **Scope** | The boundary of an access grant -- either a specific project or a group (which inherits to all projects within it). |
| **Service Account** | A non-human identity used for CI/CD pipelines, API integrations, or automated processes. Distinct from user accounts. |
| **SSO** | Single Sign-On -- authentication via Zitadel OIDC, the platform's identity provider. |
| **Tenant** | A logically isolated client environment on the platform, enforced through group hierarchy and External User flags. |
| **US Person** | Under ITAR: a US citizen, lawful permanent resident, or protected individual (asylee/refugee). Required for access to ITAR-controlled data. |
| **Workstation** | The physical or virtual device from which a user administers member access. Subject to security requirements for Maintainer+ roles. |

---

## Detailed Policy Requirements

### Requirement 1: Role-Based Access Control

**Requirement Statement**: All access to the GitLab platform is granted through one of five defined roles (Guest, Reporter, Developer, Maintainer, Owner), each with explicit capabilities and restrictions. The lowest role that enables the person to do their job is assigned.

**Rationale**: Role-based access is required by every framework in scope. Explicit role definitions prevent ambiguity and enable consistent auditing.

**Scope**: All users and service accounts on the GitLab platform.

**Implementation Guidance**:

| Role | What They Can Do | What They Cannot Do |
|------|-----------------|---------------------|
| **Guest** | View code, clone repos, view pipelines, view issues, comment on merge requests | Push code, create branches, run pipelines, modify any settings |
| **Reporter** | Everything Guest can do, plus: create/close issues, view CI artifacts, configure webhooks | Push code, create merge requests, manage any settings |
| **Developer** | Everything Reporter can do, plus: push to non-protected branches, create merge requests, run pipelines, push/delete container images | Manage project/member settings, push to protected branches (unless branch rules allow), delete projects |
| **Maintainer** | Everything Developer can do, plus: manage protected branches, manage CI/CD settings, add/remove members up to Maintainer level, manage runners, rename/archive projects | Delete projects or groups, change visibility level, share project with other groups, force-push any branch |
| **Owner** | Full control, including: delete projects/groups, change visibility, transfer projects, force-push any branch | Nothing -- Owner is unrestricted. Assign with extreme caution. |

Owner is not a default for senior staff. Owner is reserved for designated platform administrators (maximum 2 at any time) and is audited quarterly.

#### Role-to-Compliance Mapping

| Role | Data Access Level | Audit Frequency | MFA Required | Session Timeout |
|------|-------------------|-----------------|--------------|-----------------|
| Guest | Read-only, scoped | Quarterly | Yes | 12 hours |
| Reporter | Read + issue management | Quarterly | Yes | 12 hours |
| Developer | Read + write (non-protected) | Quarterly | Yes | 8 hours |
| Maintainer | Read + write + member management | Monthly | Yes (hardware key recommended) | 4 hours |
| Owner | Unrestricted | Monthly | Yes (hardware key required) | 2 hours |

#### Practical Role Selection Guide

| Scenario | Correct Role | Expiry |
|----------|-------------|--------|
| Client stakeholder reviewing project progress | Reporter + External | Engagement end date |
| Client developer contributing code | Developer + External | Engagement end date |
| Client technical lead managing their own team's access | Maintainer + External (case-by-case, requires approval) | Engagement end date |
| External security auditor reviewing code | Reporter + External | Audit window end date |
| Contractor fixing a single bug | Developer + External | Contract end date |
| New internal team member | Developer | 90 days (review at probation end) |
| Internal senior engineer | Maintainer | Permanent (annual review) |
| Platform administrator | Owner (max 2 people at any time) | Permanent (quarterly review) |
| Vendor providing integration support | Reporter + External | Statement of work end date |
| Regulator or compliance auditor | Guest + External | Audit window end date (max 30 days) |

**Compliance Evidence**: Quarterly member exports; access request issues; role selection documented in issues.

**Responsible Party**: Project Maintainers (project-level); Group Owners (group-level); Platform Admin (platform-level).

---

### Requirement 2: Client Access Control and Tenant Isolation

**Requirement Statement**: All client users must be flagged as External Users. Client access is tiered (Read-Only Stakeholder, Active Collaborator, Client Technical Lead). No client receives Owner role under any circumstances. Tenant isolation via group hierarchy and External User flags prevents cross-client data leakage.

**Rationale**: Client isolation is both a confidentiality obligation and a compliance requirement. A single cross-tenant leak could trigger breach notifications under HIPAA, GDPR, CCPA/CPRA, and CJIS simultaneously.

**Scope**: All client-facing groups and projects.

**Implementation Guidance**:

| Tier | Role | Who Gets It | Approval Required | HIPAA Relevance |
|------|------|------------|-------------------|-----------------|
| **Read-Only Stakeholder** | Reporter + External | Client executives, project sponsors, auditors | Account owner or project lead | BAA must be signed before granting access to any project containing ePHI |
| **Active Collaborator** | Developer + External | Client engineers contributing to deliverables | Account owner + internal Maintainer | BAA required; access scoped to specific project only |
| **Client Technical Lead** | Maintainer + External | Senior client contact managing their own team | Account owner + platform admin sign-off | BAA required; member management actions logged and reviewed monthly |
| **Client Admin** | Owner | **Never granted to clients** | N/A | N/A |

Maintainer grants for clients are exceptional. A client Maintainer can add new members up to their own role level. Only approve this tier when the engagement explicitly requires client-side team management, and scope it to their project only -- never to the top-level client group.

#### Client Access for HIPAA-Covered Engagements

When a client engagement involves ePHI:

- [ ] Business Associate Agreement (BAA) executed before any access is granted
- [ ] Client users provisioned to a dedicated group (never co-mingled with non-HIPAA projects)
- [ ] Group-level MFA enforcement enabled (TOTP minimum; hardware key recommended)
- [ ] Audit logging confirmed active for the group
- [ ] Access review frequency increased to monthly for all members
- [ ] All client user activity logged and retained for minimum 6 years per HIPAA requirements

#### Client Access for ITAR-Controlled Engagements

When a client engagement involves ITAR-controlled technical data or defense articles:

- [ ] US person status verified and documented for every user before any access is granted
- [ ] Foreign nationals are prohibited from access -- no exceptions without a State Department license
- [ ] Users provisioned to a dedicated ITAR-designated group (never co-mingled with non-ITAR projects)
- [ ] Citizenship/residency documentation retained in the access request issue
- [ ] Access review frequency increased to monthly
- [ ] Annual re-verification of US person status for all members

#### Client Access for CJIS-Scoped Engagements

When a client engagement involves criminal justice information (CJI):

- [ ] CJIS Security Addendum executed before any access is granted
- [ ] Personnel security screening completed per CJIS Policy 5.6
- [ ] Users provisioned to a dedicated CJIS-designated group
- [ ] Advanced authentication (MFA with hardware key) enforced per CJIS Policy 5.5
- [ ] All access logged and retained per CJIS audit requirements

#### Client Access for GDPR-Scoped Engagements

When a client engagement involves personal data of EU/EEA data subjects:

- [ ] Data Processing Agreement (DPA) executed before access is granted
- [ ] Data minimization: access limited to only the personal data categories required for the engagement
- [ ] Right to deletion: process documented for removing personal data upon data subject request
- [ ] Breach notification: 72-hour notification procedure confirmed per GDPR Article 33
- [ ] Data protection impact assessment completed if processing is high-risk

**Compliance Evidence**: External User flag verification; client access tier approvals in access request issues; BAA/DPA/CJIS Addendum execution records.

**Responsible Party**: Account Owner (per client); Platform Admin (cross-client oversight).

---

### Requirement 3: Third-Party Access Control

**Requirement Statement**: Third-party access (vendors, contractors, auditors, penetration testers, legal counsel) is distinct from client access. All third parties require legal agreements, identity verification, External User flags, MFA, expiry dates, and an internal sponsor. Access is reviewed monthly.

**Rationale**: Third parties support Helix Stax operations rather than receiving consulting deliverables. Their access patterns and risk profiles differ from clients.

**Scope**: All non-client, non-employee users.

**Implementation Guidance**:

| Category | Typical Role | Maximum Duration | Approval Authority | Special Requirements |
|----------|-------------|------------------|-------------------|---------------------|
| **Vendor (integration support)** | Reporter or Developer + External | Duration of SOW | Platform Admin | NDA signed; scoped to integration-specific project only |
| **Contractor (augmenting internal team)** | Developer + External | Contract duration | Hiring manager + Platform Admin | NDA signed; background check per engagement terms |
| **Compliance Auditor** | Guest or Reporter + External | Audit window (max 30 days) | Platform Admin | Read-only access; no write permissions under any circumstances |
| **Penetration Tester** | Developer + External | Test window (max 14 days) | Platform Admin + engagement lead | Isolated project/group; rules of engagement documented |
| **Legal Counsel** | Guest + External | Matter duration | Platform Admin | Read-only; scoped to specific matter-related project |

#### Third-Party Onboarding Requirements

- [ ] Appropriate legal agreement executed (NDA, SOW, engagement letter, or BAA as applicable)
- [ ] Identity verified against the contracting organization's employee directory or professional credentials
- [ ] For ITAR-scoped projects: US person status verified and documented
- [ ] For CJIS-scoped projects: personnel security screening completed
- [ ] External User flag set
- [ ] MFA enforced
- [ ] Expiry date set (hard limit -- no indefinite third-party access)
- [ ] Access request issue created and linked
- [ ] Sponsor identified (internal Helix Stax employee responsible for this third party's access)

All third-party access is reviewed monthly by the Platform Administrator. Any third party whose legal agreement has expired is removed within 24 hours, regardless of whether a renewal is in progress.

**Compliance Evidence**: Third-party access register; legal agreement records; monthly review artifacts.

**Responsible Party**: Platform Admin; internal sponsor (per third party).

---

### Requirement 4: Service Account Governance

**Requirement Statement**: Service accounts (non-human identities) used for CI/CD pipelines, API integrations, and automated processes are subject to stricter controls than user accounts. Every service account has a human owner, minimum scope, mandatory rotation, and documented purpose.

**Rationale**: Service accounts operate without human oversight. Compromised service credentials can cause automated, sustained data exfiltration that is harder to detect than compromised user accounts.

**Scope**: All Group Access Tokens, Project Access Tokens, Deploy Tokens, CI/CD variables, and SSH Deploy Keys.

**Implementation Guidance**:

#### Service Account Types

| Type | Use Case | Credential | Maximum Lifespan | Owner |
|------|----------|-----------|------------------|-------|
| **Group Access Token** | Cross-project automation within a group | Token (scoped to group) | 365 days | Group Maintainer |
| **Project Access Token** | Project-specific CI/CD pipelines | Token (scoped to project) | 365 days | Project Maintainer |
| **Deploy Token** | Read-only container registry or package registry access | Token (scoped to project) | 365 days | Project Maintainer |
| **CI/CD Variable (masked)** | Pipeline secrets (API keys, credentials) | Encrypted variable | Rotated every 90 days | Project Maintainer |
| **SSH Deploy Key** | Automated git clone/pull operations | SSH key pair | 365 days (rotated annually) | Project Maintainer |

#### Service Account Rules

1. **No personal access tokens for automation.** If a PAT is being used in a pipeline, replace it with a Group or Project token immediately.
2. **Every service account has a human owner.** The owner is responsible for rotation, monitoring, and decommissioning.
3. **Minimum scope, always.** A service account for reading container images gets `read_registry` scope -- not `api` scope.
4. **Rotation schedule is mandatory.** All service account credentials are rotated at least annually. CI/CD variables containing third-party API keys are rotated every 90 days.
5. **Inventory maintained.** A current inventory of all service accounts, their purpose, owner, and next rotation date is maintained in the `platform/service-accounts` project.
6. **No shared credentials.** Each pipeline or integration gets its own token. One token per purpose.
7. **Decommission on project closure.** When a project is archived or deleted, all associated service account credentials are revoked within 24 hours.

#### Service Account Audit

| Review | Frequency | Owner | Artifact |
|--------|-----------|-------|----------|
| Service account inventory reconciliation | Quarterly | Platform Admin | Inventory export with validation notes |
| Credential rotation compliance | Monthly | Project Maintainers | Rotation log in `platform/service-accounts` |
| Unused token detection | Monthly | Platform Admin | Tokens with no activity in 90+ days flagged for removal |

**Compliance Evidence**: Service account inventory; rotation logs; quarterly reconciliation artifacts.

**Responsible Party**: Project Maintainers (per account); Platform Admin (inventory oversight).

---

### Requirement 5: Onboarding and Offboarding

**Requirement Statement**: Access is granted only after completing a full onboarding checklist. Access is revoked within 24 hours of notification (4 hours for involuntary terminations). Both processes produce auditable artifacts.

**Rationale**: The gap between "person should no longer have access" and "person actually lost access" is where breaches happen. HIPAA, PCI DSS, and NIST 800-53 all specify timely termination controls.

**Scope**: All human users and service accounts.

**Implementation Guidance**:

#### Onboarding -- Human Users

- [ ] **Identity verified** -- user email matches a known corporate or client domain
- [ ] **Engagement confirmed** -- active project, contract, or employment exists for this person
- [ ] **Legal agreements signed** -- NDA, BAA, DPA, CJIS Addendum, or other required agreements executed as applicable
- [ ] **Citizenship/residency verified** -- for ITAR-scoped projects, US person status documented
- [ ] **Personnel screening completed** -- for CJIS-scoped projects, per CJIS Policy 5.6
- [ ] **Role determined** -- using the selection guide above; documented in the access request issue
- [ ] **Scope confirmed** -- group-level vs project-level assignment justified in the access request
- [ ] **External User flag set** -- required for all non-Helix Stax staff
- [ ] **MFA enforced** -- group MFA enforcement is enabled on the target group; user has enrolled
- [ ] **Expiry date set** -- required for contractors, client users, third parties, and temporary access
- [ ] **Unique user ID confirmed** -- user has their own account; no shared or generic accounts permitted
- [ ] **Access request issue linked** -- issue number recorded in the membership note field
- [ ] **User notified** -- welcome message sent with link to project-specific onboarding docs
- [ ] **Security awareness acknowledged** -- user has reviewed and accepted the acceptable use terms (for engagements handling ePHI, CDE, CJI, or ITAR data, additional training confirmation required)

#### Onboarding -- Service Accounts

- [ ] **Purpose documented** -- what the service account does and why a human account cannot be used
- [ ] **Human owner assigned** -- name and contact for the person responsible for this service account
- [ ] **Minimum scope confirmed** -- only the required permissions are granted
- [ ] **Credential stored securely** -- token stored as a masked CI/CD variable or in the secrets vault; never in code
- [ ] **Rotation date set** -- next rotation date documented in the service account inventory
- [ ] **Access request issue linked** -- same audit trail requirement as human users

#### Offboarding -- Human Users

Complete within **24 hours** of notification that a person's access should end (role change, contract end, termination, or client engagement closure). For involuntary terminations, complete within **4 hours**.

- [ ] **Remove from all projects and groups** -- use the admin user membership view to confirm full removal
- [ ] **Revoke personal access tokens** -- check Admin > Users > [user] > Access Tokens
- [ ] **Revoke impersonation tokens** -- check Admin > Users > [user] > Impersonation Tokens
- [ ] **Rotate shared credentials** -- rotate any group/project access tokens the user had access to
- [ ] **Rotate SSH keys** -- revoke and regenerate any SSH keys associated with this user's service account work
- [ ] **Verify CI/CD pipelines** -- confirm no pipeline references this user's credentials
- [ ] **Block user account** -- for terminated employees and completed engagements, block the account (do not delete -- deletion destroys audit trail)
- [ ] **Document removal** -- update the original access request issue with removal date, reason, and actions taken; close the issue
- [ ] **Cross-tenant verification** -- for client offboarding, confirm no residual access exists to any other client group
- [ ] **Notify stakeholders** -- inform the user's manager or engagement lead that access has been revoked
- [ ] **Evidence preserved** -- screenshot or export of the membership page before and after removal, attached to the issue
- [ ] **GDPR/CCPA considerations** -- if user's personal data must be deleted per data subject request, process per applicable privacy framework while preserving audit trail integrity

#### Offboarding -- Service Accounts

- [ ] **Revoke credential** -- delete the token, deploy key, or CI/CD variable
- [ ] **Update inventory** -- mark the service account as decommissioned in the inventory
- [ ] **Verify dependent pipelines** -- confirm no pipeline depends on the revoked credential (or update them)
- [ ] **Document in access request issue** -- same audit trail as human users

**Compliance Evidence**: Completed onboarding/offboarding issue checklists; member page exports (before/after); credential revocation confirmations.

**Responsible Party**: Hiring manager or engagement lead (initiation); Platform Admin (execution and verification).

---

### Requirement 6: Access Reviews

**Requirement Statement**: Access is reviewed on a defined schedule. Reviews produce documented artifacts. Users failing any review check are removed or downgraded immediately.

**Rationale**: Access accumulates. Without regular reviews, people retain permissions long after they need them. SOC 2, PCI DSS, HIPAA, and NIST 800-53 all require periodic access validation.

**Scope**: All users and service accounts across all groups and projects.

**Implementation Guidance**:

| Review Type | Frequency | Owner | Artifact |
|-------------|-----------|-------|----------|
| Project-level membership audit | Quarterly | Project Maintainer | Export of members page + review notes |
| Group-level membership audit | Quarterly | Group Owner | Members export (Admin > Groups > [group] > Members) |
| Owner role audit | Quarterly | Platform Admin | List of all Owner-role users across all groups |
| Expired/inactive account audit | Monthly | Platform Admin | Users with no activity in 90+ days |
| Service account credential review | Quarterly | Platform Admin | Service account inventory reconciliation |
| Third-party access review | Monthly | Platform Admin | Third-party access register |
| HIPAA-scoped project review | Monthly | Platform Admin + Engagement Lead | Access list for all ePHI-containing projects |
| CJIS-scoped project review | Monthly | Platform Admin + Engagement Lead | Access list for all CJI-containing projects |
| ITAR-scoped project review | Monthly | Platform Admin + Engagement Lead | Access list + US person verification |
| Client access closure verification | At engagement end | Account Owner | Offboarding checklist issue, closed |
| Privileged account review (Maintainer+) | Monthly | Platform Admin | List of all Maintainer and Owner accounts with justification |

**Quarterly review due dates**: Last Friday of March, June, September, December.

#### Access Review Procedure

1. Export the members list for your group/project.
2. For each member, verify:
   - They still require their current role
   - Their engagement, employment, or contract is still active
   - No role elevation occurred without a documented access request
   - Their MFA is still enrolled and active
   - Their access expiry date is still appropriate
   - For ITAR-scoped projects: US person status is still valid
   - For CJIS-scoped projects: personnel screening is still current
3. Remove or downgrade any member that fails any check.
4. Create an issue titled `Access Review [Group/Project] [Quarter YYYY]` with the checklist completed.
5. Attach or link the exported member list as evidence.
6. For any changes made, document the before state and the after state in the issue.

**Compliance Evidence**: Quarterly review issues with attached member exports; monthly privileged account review artifacts.

**Responsible Party**: Project Maintainers (project-level); Group Owners (group-level); Platform Admin (platform-level and oversight).

---

### Requirement 7: Emergency Access (Break Glass)

**Requirement Statement**: Emergency elevated access is available when production systems are impacted and normal approval channels are unavailable. Break glass access requires two-person approval, has a 48-hour maximum, and triggers a mandatory post-incident review.

**Rationale**: HIPAA 164.312(a)(2)(ii) explicitly requires emergency access procedures. Incident response cannot wait for business-hours approval chains. But uncontrolled emergency access is the top vector for insider threats.

**Scope**: All elevated access requests outside normal approval flow.

**Implementation Guidance**:

#### Conditions for Emergency Access

All three conditions must be true:

1. **Production system is impacted or at imminent risk** -- not convenience, not "faster this way"
2. **Normal approval chain is unavailable** -- you have attempted to reach the Platform Admin and your direct manager and received no response within 30 minutes
3. **Delay would cause material harm** -- data loss, security breach, service outage, or compliance violation

#### Break Glass Procedure

| Step | Action | Timeframe |
|------|--------|-----------|
| 1 | Open an emergency issue in `platform/access-requests` titled `BREAK GLASS: [reason] -- [date]` | Immediate |
| 2 | Tag the Platform Admin and your direct manager (or on-call lead) in the issue | Immediate |
| 3 | Document: minimum role required, specific scope (project/group), estimated time window (max 48 hours), and what you intend to do with the access | Before access is granted |
| 4 | Obtain approval from at least one of the two tagged approvers (comment in the issue) | Before access is granted |
| 5 | Grant access with a **hard expiry date** -- maximum 48 hours from grant time | Immediate after approval |
| 6 | The granting admin documents the exact grant details in the issue immediately after | Within 15 minutes of grant |
| 7 | Perform only the actions necessary to resolve the incident -- nothing else | During access window |
| 8 | Revoke access manually at or before expiry -- do not rely on automatic expiry alone | At or before expiry |
| 9 | Document what was accessed and what actions were taken in the issue | Within 4 hours of revocation |
| 10 | Close the issue with a complete incident timeline | Within 24 hours |

#### Break Glass Rules

- **Two-person approval is not optional.** Granting yourself elevated access without approval is a policy violation regardless of urgency.
- **48-hour maximum.** No break glass access persists beyond 48 hours. If the incident requires longer elevated access, a standard access request must be filed.
- **All break glass events are audited.** The Platform Admin reviews every break glass issue in the next monthly review.
- **Break glass does not override tenant isolation.** Emergency access to one client's project does not grant access to another client's project.
- **Forensic logging.** All actions taken during a break glass window are captured in GitLab audit events and retained per the access logging retention schedule.

#### Post-Incident Review

Every break glass event triggers a post-incident review within 5 business days:

- [ ] Was the emergency genuine?
- [ ] Was the minimum necessary access granted?
- [ ] Were all actions within scope of the stated purpose?
- [ ] Were any changes made that need to be reviewed or reverted?
- [ ] Should the access request process be improved to prevent future emergencies of this type?

**Compliance Evidence**: Break glass issues with full timelines; post-incident review documentation; audit event exports for the access window.

**Responsible Party**: First responder (initiation); Platform Admin (oversight and post-incident review).

---

### Requirement 8: Session Management

**Requirement Statement**: Sessions are terminated based on role-specific idle and absolute timeouts. Concurrent sessions are limited. Sensitive actions require re-authentication regardless of session state.

**Rationale**: Stolen session cookies provide indefinite access without timeouts. Concurrent session limits reduce the blast radius of credential compromise. HIPAA 164.312(a)(2)(iii) explicitly requires automatic logoff.

**Scope**: All authenticated sessions to the GitLab platform.

**Implementation Guidance**:

| Role | Idle Timeout | Absolute Timeout | Concurrent Sessions |
|------|-------------|------------------|-------------------|
| Guest / Reporter | 12 hours | 24 hours | Unlimited |
| Developer | 8 hours | 16 hours | 5 maximum |
| Maintainer | 4 hours | 8 hours | 3 maximum |
| Owner | 2 hours | 4 hours | 2 maximum |
| Service Account (API) | N/A (token-based) | Token expiry | N/A |

#### Session Rules

1. **Idle lockout.** Sessions that exceed the idle timeout are terminated automatically. The user must re-authenticate.
2. **Absolute timeout.** Regardless of activity, sessions are terminated at the absolute timeout. This prevents stolen session cookies from providing indefinite access.
3. **Concurrent session limits.** Users exceeding their concurrent session limit have their oldest session terminated.
4. **Re-authentication for sensitive actions.** The following actions require re-authentication regardless of session state:
   - Adding or removing members
   - Changing project or group visibility
   - Modifying protected branch rules
   - Creating or revoking access tokens
   - Accessing admin panel settings
5. **Session binding.** Sessions are bound to the originating IP range. A session used from a new IP requires re-authentication.

**Compliance Evidence**: Session configuration exports; audit logs showing session terminations.

**Responsible Party**: Platform Admin (configuration); Zitadel administrator (SSO session policy).

---

### Requirement 9: Privileged Access Workstation Requirements

**Requirement Statement**: Users with Maintainer or Owner roles must administer member access from devices meeting defined security requirements including disk encryption, endpoint protection, screen lock, and network security.

**Rationale**: A compromised admin workstation with a valid session can bypass every logical access control in this policy. The workstation is the weakest link.

**Scope**: All devices used by Maintainer or Owner role holders to perform member management actions.

**Implementation Guidance**:

| Requirement | Maintainer | Owner |
|------------|-----------|-------|
| Disk encryption enabled (BitLocker, FileVault, LUKS) | Required | Required |
| OS auto-updates enabled | Required | Required |
| Screen lock (5 minutes or less) | Required | Required |
| Endpoint protection (EDR or antivirus) active | Required | Required |
| No jailbroken or rooted devices | Required | Required |
| Hardware security key for MFA | Recommended | Required |
| Managed device (MDM enrolled) | Recommended | Required |
| VPN or Zero Trust network access (Cloudflare WARP) | Required for remote access | Required |
| No shared or public computers | Required | Required |

Privileged access workstation compliance is verified:
- At initial provisioning of Maintainer or Owner role
- Annually during the platform administrator review
- Upon report of a security incident involving the user's device

Non-compliant workstations result in access suspension until compliance is restored.

**Compliance Evidence**: Workstation compliance attestations; MDM enrollment records.

**Responsible Party**: Individual Maintainer/Owner (self-attestation); Platform Admin (verification).

---

### Requirement 10: Segregation of Duties

**Requirement Statement**: No single individual controls both the request and the approval of an access grant, or both the granting and the auditing of access.

**Rationale**: NIST 800-53 AC-5, SOC 2 CC6.1, and CMMC AC.L2-3.1.4 all require separation of duties. This control prevents unilateral access decisions that could enable fraud or data theft.

**Scope**: All access management functions.

**Implementation Guidance**:

| Function | Who Can Perform | Who Cannot Also Perform |
|----------|----------------|------------------------|
| **Request access** | Any user | Cannot also approve their own request |
| **Approve access requests** | Project Maintainer, Group Owner, Platform Admin | Cannot approve their own access requests |
| **Grant access (execute)** | Project Maintainer, Group Owner, Platform Admin | Should not be the same person who approved (where staffing permits) |
| **Review/audit access** | Platform Admin, designated auditor | Should not be the sole person who grants access to the scope being audited |
| **Revoke access** | Project Maintainer, Group Owner, Platform Admin | No restriction (revocation is risk-reducing) |
| **Modify access policy** | Platform Admin | Cannot be the sole reviewer of the policy change |
| **Break glass approval** | Platform Admin, direct manager, on-call lead | Cannot approve their own break glass request |

#### Conflict Rules

| Conflict | Resolution |
|----------|-----------|
| Only one Platform Admin available | Document the conflict; second review within 5 business days by a Maintainer |
| Reviewer is also the only person with grant access | Acceptable with documentation; flag for next audit cycle |
| User needs to request and approve in the same workflow | Not permitted; escalate to the next level of authority |

**Compliance Evidence**: Access request issues showing separate requestor and approver; quarterly review showing reviewer independence.

**Responsible Party**: Platform Admin (enforcement); all Maintainers and Owners (compliance).

---

## Roles and Responsibilities

### Role Definitions

| Role | Responsibilities | Accountable For |
|------|------------------|-----------------|
| **Policy Owner** (Platform Admin) | Maintain policy, respond to policy questions, conduct reviews | Policy accuracy, annual review, cross-framework compliance |
| **Compliance Lead** | Audit compliance, track remediation, map controls | Compliance status, audit readiness, evidence collection |
| **Security Lead** | Investigate policy violations, conduct incident response | Incident containment, forensic analysis |
| **Project Maintainer** | Implement technical controls, manage project-level access | Project configuration, member management within scope |
| **Group Owner** | Manage group-level access, oversee tenant isolation | Group membership, client isolation |
| **All Employees** | Follow policy, report violations, complete training | Policy adherence, timely violation reporting |
| **Internal Sponsor** | Oversee third-party access, ensure legal agreements current | Third-party compliance, timely offboarding |

---

## Exceptions and Waivers

### Exception Process

**Exceptions to this policy may be granted ONLY under these conditions:**

1. **Exception request submitted** to policy owner with business justification
2. **Risk assessment completed** identifying the security impact and specific frameworks affected
3. **Mitigation controls defined** to offset the risk
4. **Approval by** Platform Admin + CEO
5. **Documented in** exception register with expiration date (max 12 months)
6. **Re-approval required** before expiration

**Exception register location**: `docs/policies/exception-register.md`

**Exceptions that cannot be granted** (no waiver possible):
- ITAR US person requirement for ITAR-scoped projects (federal law -- no organizational override)
- CJIS personnel screening for CJI access (CJIS Policy mandatory)
- MFA requirement for any role (baseline security -- no waiver)

---

## Policy Violation and Enforcement

### Prohibited Actions

The following actions are **never permitted** regardless of role, unless a documented exception has been approved by the Platform Administrator:

| Prohibited Action | Applies To | Compliance Reference |
|-------------------|-----------|---------------------|
| Sharing credentials, tokens, or SSH keys with another person | All roles | HIPAA 164.312(d), SOC 2 CC6.1, NIST IA-5, CJIS 5.5 |
| Using a personal access token for automated processes (use Group/Project tokens) | All roles | SOC 2 CC6.1, CIS v8 5.4 |
| Using shared or generic accounts (every user must have a unique identity) | All roles | HIPAA 164.312(a)(2)(i), PCI DSS 8.1, NIST IA-2, CJIS 5.5, GDPR Art. 5(1)(f) |
| Granting a client access above their approved tier | Maintainer, Owner | SOC 2 CC6.3, HIPAA 164.308(a)(4) |
| Granting any user a role higher than their own current role | Maintainer | SOC 2 CC6.3, NIST AC-6 |
| Adding members to a group or project without a linked access request issue | Maintainer, Owner | SOC 2 CC6.2, ISO A.5.18 |
| Disabling branch protection rules on production branches | Maintainer, Owner | SOC 2 CC6.1, NIST AC-3 |
| Changing a project's visibility level to Internal or Public | Owner | SOC 2 CC6.6, ISO A.8.3 |
| Sharing a project with a group outside the client's assigned group tree | Owner | SOC 2 CC6.7, HIPAA 164.312(a)(1) |
| Granting Owner role to any client user | Platform Admin | SOC 2 CC6.1, HIPAA 164.308(a)(3) |
| Retaining access after an engagement ends | All roles | SOC 2 CC6.3, HIPAA 164.308(a)(3)(ii)(C), NIST PS-4, GDPR Art. 5(1)(e) |
| Storing tokens or credentials in code repositories | All roles | SOC 2 CC6.1, PCI DSS 8.3, NIST IA-5 |
| Disabling or circumventing MFA | All roles | HIPAA 164.312(d), PCI DSS 8.2, NIST IA-2(1), CJIS 5.5, FedRAMP IA-2(1) |
| Accessing projects outside your authorized scope | All roles | SOC 2 CC6.6, HIPAA 164.312(a)(1), NIST AC-3 |
| Granting access to non-US persons for ITAR-scoped projects | All roles | 22 CFR 120-130 (ITAR) |
| Processing personal data beyond the documented purpose | All roles | GDPR Art. 5(1)(b), CCPA/CPRA Sec. 1798.100 |

### Violation Reporting

**Any policy violations must be reported to:**

- **Platform Admin**: admin@helixstax.com (critical violations)
- **Engagement Lead**: Per engagement contact (client-related violations)

All violations are reported by opening a SECURITY issue in `platform/access-requests`.

### Consequences of Violation

#### Severity Classification

| Severity | Description | Examples | Response Time |
|----------|------------|---------|---------------|
| **Critical** | Active unauthorized access to sensitive data; credential compromise confirmed | Stolen PAT used to access client project; unauthorized access to ePHI/CJI/CUI/ITAR data | Immediate (within 1 hour) |
| **High** | Policy violation with potential data exposure | Shared credentials discovered; access granted without approval; client access to wrong tenant | Within 4 hours |
| **Medium** | Policy violation without confirmed data exposure | Expired access not revoked on time; missing access request documentation; MFA not enforced | Within 1 business day |
| **Low** | Process deviation with minimal risk | Access review completed late; service account inventory out of date | Within 5 business days |

#### Response Procedure

| Step | Action | Owner |
|------|--------|-------|
| 1 | **Contain** -- Revoke the compromised or unauthorized access immediately. Block the user account if necessary. | First responder (any Maintainer or Owner) |
| 2 | **Report** -- Open a SECURITY issue in `platform/access-requests` titled `INCIDENT: [brief description] -- [date]`. Tag the Platform Admin. | First responder |
| 3 | **Assess** -- Determine scope: what was accessed, by whom, for how long, and what data was potentially exposed. | Platform Admin |
| 4 | **Remediate** -- Rotate affected credentials. Revoke and re-provision access as needed. Patch the process gap that allowed the violation. | Platform Admin + relevant Maintainers |
| 5 | **Notify** -- For ePHI incidents: assess HIPAA breach notification (164.408). For CDE incidents: assess PCI DSS reporting. For GDPR-scoped data: 72-hour supervisory authority notification per Art. 33. For CJI incidents: notify CJIS Systems Agency. For ITAR incidents: notify DDTC per 22 CFR 127. For CCPA/CPRA: assess consumer notification. For all: notify affected internal stakeholders. | Platform Admin |
| 6 | **Document** -- Complete incident record: timeline, root cause, remediation actions, preventive measures. | Platform Admin |
| 7 | **Review** -- Conduct post-incident review within 5 business days. Update this policy if the incident reveals a gap. | Platform Admin |

#### Consequence Matrix

| Occurrence | Internal Staff | Client Users | Third Parties |
|-----------|---------------|-------------|---------------|
| First (Low/Medium) | Documented warning; mandatory policy review | Engagement lead notified; access re-scoped | Sponsor notified; access re-scoped |
| First (High/Critical) | Immediate access suspension pending investigation | Immediate access revocation; engagement lead and client executive notified | Immediate access revocation; legal review of agreement terms |
| Repeat | Access suspension; escalation to HR | Access revocation; contract review | Access revocation; vendor relationship review |

---

## Escalation -- Access Requests

| Situation | Contact | SLA |
|-----------|---------|-----|
| New access request (standard) | Open issue in `platform/access-requests` | 1 business day |
| Access modification (role change or scope change) | Open issue in `platform/access-requests` | 1 business day |
| Emergency access | Break glass procedure above | 2 hours |
| Access dispute or policy question | Tag `@platform-admin` in issue | Same business day |
| Suspected unauthorized access | Open a SECURITY issue immediately, tag `@platform-admin` | Immediate |
| HIPAA-related access concern | Tag `@platform-admin` + engagement lead | Within 4 hours |
| CJIS-related access concern | Tag `@platform-admin` + engagement lead + CJIS point of contact | Within 4 hours |
| ITAR-related access concern | Tag `@platform-admin` + engagement lead | Immediate |
| GDPR data subject access/deletion request | Tag `@platform-admin` + engagement lead | Within 72 hours |
| Service account credential exposure | Open a SECURITY issue, rotate credential immediately | Immediate |

All access requests must be submitted as issues -- not chat, not email, not verbal. The issue is the audit artifact.

---

## Implementation and Monitoring

### Control Implementation

| Control | Implementation Method | Responsibility | Timeline |
|---------|----------------------|-----------------|----------|
| Role-based access matrix | Manual (GitLab admin) | Platform Admin | In effect |
| External User flag enforcement | Manual (GitLab admin) | Platform Admin | In effect |
| MFA enforcement | Automated (Zitadel OIDC + GitLab group policy) | Platform Admin | In effect |
| Session timeouts | Automated (GitLab configuration) | Platform Admin | In effect |
| Access expiry dates | Manual (set on grant) / Automated (GitLab expiry) | Maintainers | In effect |
| Audit logging | Automated (GitLab audit events) | Platform Admin | In effect |
| Service account rotation | Manual (per rotation schedule) | Project Maintainers | Ongoing |
| Access reviews | Manual (quarterly export and review) | Maintainers, Platform Admin | Quarterly |

### Monitoring and Compliance Verification

**How compliance is monitored:**

- [x] **Manual audit**: Quarterly access reviews (last Friday of March, June, September, December)
- [x] **Automated detection**: GitLab audit events (reviewed monthly by Platform Admin)
- [x] **User certification**: Annual attestation required for all Maintainer+ users
- [x] **Third-party validation**: Annual SOC 2 / ISO 27001 audit (when initiated)

### Key Control Indicators (KCIs)

| Indicator | Target | Frequency | Owner | Current Status |
|-----------|--------|-----------|-------|----------------|
| % users with MFA enabled | 100% | Monthly | Platform Admin | Tracking |
| Access violations detected | <5/month | Monthly | Platform Admin | Tracking |
| Policy training completion | 100% | Quarterly | Platform Admin | Tracking |
| Offboarding completed within SLA | 100% | Monthly | Platform Admin | Tracking |
| Service accounts with current rotation | 100% | Quarterly | Platform Admin | Tracking |
| Break glass events | <2/quarter | Quarterly | Platform Admin | Tracking |
| Third-party access with expired agreements | 0 | Monthly | Platform Admin | Tracking |

---

## Access Logging and Evidence

### What Gets Logged

GitLab audit events capture the following access-related actions automatically:

| Event Category | Specific Events Logged |
|----------------|----------------------|
| **Authentication** | Login success, login failure, MFA challenge, MFA failure, session creation, session termination, SSO authentication |
| **Member management** | Member added, member removed, member role changed, member expiry set/modified, External User flag changed |
| **Token lifecycle** | PAT created, PAT revoked, Group token created, Group token revoked, Project token created, Project token revoked, Deploy token created, Deploy token revoked |
| **Permission changes** | Protected branch rules modified, group visibility changed, project visibility changed, project transferred, group shared |
| **Administrative** | User blocked, user unblocked, user deleted, admin mode entered, impersonation started, impersonation stopped |
| **SSH key management** | SSH key added, SSH key removed |

### Retention Schedule

| Log Type | Minimum Retention | Compliance Driver |
|----------|-------------------|------------------|
| Authentication events | 1 year | SOC 2 CC7.1, ISO 27001 A.8.15 |
| Member management events | 3 years | SOC 2 CC6.2, NIST 800-53 AU-11 |
| Token lifecycle events | 1 year | SOC 2 CC6.1, CIS v8 5.2 |
| Permission changes | 3 years | SOC 2 CC6.3, ISO 27001 A.5.18 |
| Administrative events | 3 years | NIST 800-53 AU-6 |
| HIPAA-scoped project events | 6 years | HIPAA 164.312(b), 164.530(j) |
| PCI-scoped project events | 1 year | PCI DSS 10.7 |
| CJIS-scoped project events | 3 years | CJIS Security Policy 5.4 |
| ITAR-scoped project events | 5 years | 22 CFR 122.5 |
| GDPR-scoped project events | Duration of processing + 3 years | GDPR Art. 5(2) (accountability) |
| Access review artifacts | 3 years | SOC 2 CC6.3, ISO 27001 A.5.18 |
| Break glass incident records | 3 years | SOC 2 CC6.1, NIST 800-53 AC-2(2) |

### Evidence Collection for Auditors

When an auditor requests access control evidence, provide:

1. **Access request issues** -- export from `platform/access-requests` project, filtered by date range
2. **Member exports** -- CSV export from Admin > Groups > [group] > Members for each in-scope group
3. **Quarterly review issues** -- search issues titled `Access Review [*] [Quarter YYYY]`
4. **Audit event logs** -- export from Admin > Monitoring > Audit Events, filtered by event type and date range
5. **Service account inventory** -- current inventory from `platform/service-accounts`
6. **Break glass records** -- issues titled `BREAK GLASS:*` from `platform/access-requests`
7. **Policy document** -- this document, versioned and dated
8. **ITAR compliance records** -- US person verification documentation (for ITAR-scoped audits)
9. **CJIS compliance records** -- personnel screening documentation (for CJIS-scoped audits)
10. **Privacy impact assessments** -- DPIAs for GDPR-scoped engagements

All evidence is provided as read-only exports. Auditors do not receive write access to any system.

---

## Policy Training and Awareness

### Training Requirements

**All employees must:**

- [ ] Complete this policy training upon onboarding
- [ ] Complete annual policy refresh training
- [ ] Acknowledge understanding via signed attestation

**Additional training required for:**

| Data Type | Training | Frequency |
|-----------|----------|-----------|
| ePHI (HIPAA) | HIPAA security awareness | Annual |
| CDE (PCI DSS) | PCI DSS cardholder data handling | Annual |
| CJI (CJIS) | CJIS security awareness | Biennial |
| ITAR-controlled data | ITAR compliance and export control | Annual |
| EU/EEA personal data (GDPR) | GDPR data protection awareness | Annual |
| CA consumer data (CCPA/CPRA) | CCPA/CPRA privacy awareness | Annual |

**Training provided by**: Platform Admin
**Completion tracking**: Access request issues (training acknowledgment recorded)

---

## Policy Review and Updates

### Review Schedule

- [x] **Quarterly review** (with access reviews -- last Friday of March, June, September, December)
- [x] **Triggered review** (if control is violated, framework changes, or new framework adopted)
- [ ] **Sunset date**: This policy is valid until 2027-03-27 (annual renewal required)

### Change Management

If this policy requires updates:

1. **Propose** -- Open an issue in `platform/policy-changes` describing the proposed change and rationale
2. **Review** -- Platform Admin reviews; for material changes, a second reviewer is required
3. **Approve** -- Platform Admin approves (or the second reviewer, if the Platform Admin proposed the change)
4. **Implement** -- Update this document; update the version number and history table
5. **Communicate** -- Notify all Maintainers and Owners of the change via the platform announcement channel
6. **Deploy** -- Update the GitLab Member Guidelines (Admin Area > Appearance)

### Version History

| Version | Date | Author | Summary |
|---------|------|--------|---------|
| 1.0 | 2026-03-26 | Wakeem Williams | Initial policy |
| 2.0 | 2026-03-27 | Wakeem Williams | Restructured to compliance template; added FedRAMP, StateRAMP, CJIS, ITAR, GDPR, CCPA/CPRA, TX-RAMP, IL-RAMP framework mappings; added privacy-specific onboarding/offboarding controls; added ITAR US person verification procedures |

---

## Related Policies and Documents

**Related policies**:
- [GitLab Terms and Privacy Policy](../policies/gitlab-terms-and-privacy.md)
- Exception Register: `docs/policies/exception-register.md`

**Supporting procedures/runbooks**:
- Access request workflow: `platform/access-requests` project
- Service account inventory: `platform/service-accounts` project
- Policy change workflow: `platform/policy-changes` project

**Standards/frameworks referenced**:
- NIST SP 800-53 Rev 5
- NIST Cybersecurity Framework 2.0
- SOC 2 Type II Trust Services Criteria
- ISO 27001:2022 Annex A
- HIPAA Security Rule (45 CFR Part 164)
- PCI DSS 4.0
- CIS Controls v8
- CMMC 2.0
- FedRAMP (NIST 800-53 Moderate/High baselines)
- StateRAMP
- CJIS Security Policy v5.9
- ITAR (22 CFR 120-130)
- GDPR (Regulation (EU) 2016/679)
- CCPA/CPRA (Cal. Civ. Code Sec. 1798.100 et seq.)
- TX-RAMP
- IL-RAMP

---

## Compliance Mapping

### Framework Mapping

<details>
<summary><strong>HIPAA Security Rule (45 CFR Part 164)</strong></summary>

Applies to all engagements involving electronic protected health information (ePHI). A signed BAA is required before any access is granted to HIPAA-scoped projects.

| HIPAA Control | Requirement | How This Policy Satisfies It |
|---------------|-------------|------------------------------|
| **164.312(a)(1)** -- Access Control | Implement technical policies to allow access only to persons or software that have been granted access rights | Role-based access matrix with five defined levels; External User flag for tenant isolation; project/group-level scoping; access request issue required before any grant |
| **164.312(a)(2)(i)** -- Unique User Identification | Assign a unique name and/or number for identifying and tracking user identity | Every user has a unique GitLab account; shared/generic accounts are prohibited; service accounts are individually tracked in inventory |
| **164.312(a)(2)(ii)** -- Emergency Access Procedure | Establish procedures for obtaining necessary ePHI during an emergency | Break glass procedure with two-person approval, 48-hour maximum, mandatory post-incident review, and forensic logging |
| **164.312(a)(2)(iii)** -- Automatic Logoff | Implement electronic procedures that terminate sessions after predetermined inactivity | Session timeout policy: idle timeouts from 2 hours (Owner) to 12 hours (Guest); absolute timeouts enforced; re-authentication required for sensitive actions |
| **164.312(a)(2)(iv)** -- Encryption and Decryption | Implement mechanism to encrypt and decrypt ePHI | GitLab enforces TLS for all connections; data at rest encrypted via platform infrastructure; PAW requirements mandate disk encryption |
| **164.312(b)** -- Audit Controls | Implement mechanisms to record and examine activity in systems containing ePHI | GitLab audit events capture all access-related actions; HIPAA-scoped logs retained 6 years; evidence collection procedure documented for auditors |
| **164.312(c)(1)** -- Integrity Controls | Implement policies to protect ePHI from improper alteration or destruction | Protected branch rules prevent unauthorized code changes; role-based write restrictions; merge request approvals required |
| **164.312(d)** -- Person or Entity Authentication | Implement procedures to verify identity of person or entity seeking access | MFA required for all users; hardware security keys required for Owner role; SSO via Zitadel OIDC; re-authentication for sensitive actions |
| **164.308(a)(3)(i)** -- Workforce Security | Implement policies to ensure workforce members have appropriate access | Onboarding checklist requires identity verification, engagement confirmation, role justification, and MFA enrollment before access is granted |
| **164.308(a)(3)(ii)(A)** -- Authorization and/or Supervision | Implement procedures for authorizing access to ePHI | Access requests require documented approval; client access tiers define maximum permissions per engagement type; approvals documented in issues |
| **164.308(a)(3)(ii)(B)** -- Workforce Clearance Procedure | Implement procedures to determine access appropriateness | Role selection guide maps job functions to minimum roles; quarterly access reviews validate ongoing appropriateness; HIPAA-scoped projects reviewed monthly |
| **164.308(a)(3)(ii)(C)** -- Termination Procedures | Implement procedures for terminating access when employment or engagement ends | Offboarding checklist: 24-hour standard, 4-hour involuntary; account blocking; credential rotation; cross-tenant verification; evidence preserved |
| **164.308(a)(4)(i)** -- Information Access Management | Implement policies for authorizing access to ePHI | This entire policy; principle of least privilege; minimum role, minimum scope, minimum duration |
| **164.308(a)(4)(ii)(B)** -- Access Authorization | Implement policies for granting access to ePHI | Client access tiers; approval authority matrix; BAA required before access to ePHI-containing projects |
| **164.308(a)(4)(ii)(C)** -- Access Establishment and Modification | Implement policies for establishing, documenting, reviewing, and modifying access | Onboarding checklist (establishment); access review schedule (review); access request issues (documentation); offboarding checklist (modification/termination) |
| **164.308(a)(5)(ii)(C)** -- Log-in Monitoring | Procedures for monitoring log-in attempts and reporting discrepancies | GitLab audit events log all authentication events including failures; session management policy limits concurrent sessions; failed login alerts configured |
| **164.314(a)(1)** -- Business Associate Requirements | BAA required before business associate access to PHI | BAA execution is a prerequisite in the client access onboarding checklist for HIPAA-scoped engagements; BAA status verified in quarterly reviews |

</details>

<details>
<summary><strong>SOC 2 Type II -- Trust Services Criteria</strong></summary>

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **CC6.1** | The entity implements logical access security software, infrastructure, and architectures over protected information assets | Role-based access matrix with five levels; External User flag for multi-tenant isolation; MFA enforced at group level; SSO via Zitadel; protected branch rules; session management with timeouts; PAW requirements for privileged users |
| **CC6.2** | Prior to issuing system credentials and granting system access, the entity registers and authorizes new internal and external users | Onboarding checklist requires identity verification, engagement confirmation, role justification, scope confirmation, MFA enrollment, and linked access request issue -- all before access is granted |
| **CC6.3** | The entity authorizes, modifies, or removes access based on roles, responsibilities, or changes | Offboarding checklist with 24-hour/4-hour SLA; quarterly access reviews with documented artifacts; access modification requires new access request issue; role changes documented with justification |
| **CC6.6** | The entity implements logical access security measures to protect against threats from sources outside its system boundaries | External User flag mandatory for all non-staff; client access tiers restrict maximum permissions; third-party access policy with sponsor requirements; tenant isolation via group hierarchy |
| **CC6.7** | The entity restricts the transmission, movement, and removal of information to authorized internal and external users and processes | Project-level scoping; group isolation per client; prohibited action: sharing project with unauthorized groups; prohibited action: changing visibility to Internal or Public; service account minimum scope |
| **CC6.8** | The entity implements controls to prevent or detect and act upon the introduction of unauthorized or malicious software | Protected branch rules prevent direct pushes to production; merge request approvals required; CI/CD pipeline security; container image scanning via Harbor |
| **CC7.1** | The entity monitors system components for anomalies indicative of malicious acts, natural disasters, and errors | GitLab audit events capture all access-related actions; login monitoring (success and failure); session management with concurrent limits; monthly inactive account audit; access logging with defined retention |
| **CC7.2** | The entity monitors system components for anomalies affecting its ability to meet objectives | Quarterly access reviews; monthly privileged account reviews; monthly third-party access reviews; service account inventory reconciliation; break glass event auditing; incident response procedure |

</details>

<details>
<summary><strong>ISO 27001:2022 Annex A</strong></summary>

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **A.5.10** | Rules for acceptable use and handling of information must be identified, documented, and implemented | This policy document; role definitions with explicit "Can Do" and "Cannot Do"; prohibited actions table; incident response for violations |
| **A.5.15** | Rules to control physical and logical access must be established based on business and security requirements | Role-based access matrix; principle of least privilege (minimum role, scope, duration); client access tiers; third-party access categories; segregation of duties matrix |
| **A.5.16** | The full lifecycle of identities must be managed | Unique user IDs required (no shared accounts); onboarding checklist (provisioning); quarterly access reviews (validation); offboarding checklist (deprovisioning); account blocking not deletion (audit trail preservation) |
| **A.5.17** | Allocation and management of authentication information must be controlled | MFA mandatory for all users; hardware keys required/recommended by role; PAT policy (no PATs for automation); service account credential rotation schedule; token scope restrictions |
| **A.5.18** | Access rights must be provisioned, reviewed, modified, and removed in accordance with policy | Onboarding (provisioning); quarterly access reviews (review); access request issues (modification); offboarding within 24/4 hours (removal); all changes documented in issues |
| **A.8.2** | The allocation and use of privileged access rights must be restricted and managed | Owner limited to 2 platform administrators; Maintainer grants for clients require platform admin sign-off; monthly privileged account review; break glass procedure for emergency elevation; PAW requirements |
| **A.8.3** | Access to information must be restricted in accordance with the established policy | Project visibility controls; group isolation per client; External User flag enforcement; protected branch rules; prohibited actions list; service account minimum scope |
| **A.8.5** | Secure authentication technologies and procedures must be established | MFA at group level; Zitadel OIDC SSO; session timeouts by role; re-authentication for sensitive actions; hardware security keys for privileged roles; concurrent session limits |

</details>

<details>
<summary><strong>NIST Cybersecurity Framework 2.0</strong></summary>

| Subcategory | Requirement | How This Policy Satisfies It |
|-------------|-------------|------------------------------|
| **PR.AA-01** | Identities and credentials for authorized users, services, and hardware are managed | Unique user accounts; service account inventory with human owners; credential rotation schedule; onboarding/offboarding procedures; PAT and SSH key governance |
| **PR.AA-02** | Identities are proofed and bound to credentials based on interaction context | Identity verification in onboarding checklist (email domain matching, engagement confirmation); third-party identity verified against contracting organization |
| **PR.AA-03** | Users, services, and hardware are authenticated | MFA enforced at group level via Zitadel OIDC SSO; hardware security keys required for Owner; session management with re-authentication for sensitive actions; failed login monitoring |
| **PR.AA-04** | Identity assertions are protected, conveyed, and verified | SSO via Zitadel OIDC provides identity assertions; session binding to IP range; token-based authentication for service accounts with defined scopes and expiry |
| **PR.AA-05** | Access permissions, entitlements, and authorizations are defined, managed, enforced, and reviewed | This entire policy; role matrix; least privilege principle; quarterly access reviews; segregation of duties; client tiers; third-party categories; access request issue workflow |
| **PR.AA-06** | Physical access to assets is managed, monitored, and enforced | PAW requirements for privileged roles (disk encryption, screen lock, endpoint protection); no shared/public computers for Maintainer+; Cloudflare WARP for remote access |

</details>

<details>
<summary><strong>NIST 800-53 Rev 5 (also FedRAMP/StateRAMP/TX-RAMP/IL-RAMP baseline)</strong></summary>

This mapping serves as the control baseline for FedRAMP Moderate, FedRAMP High, StateRAMP, TX-RAMP, and IL-RAMP. These programs use NIST 800-53 Rev 5 controls with program-specific parameters.

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **AC-2** | Manage system accounts including establishing, activating, modifying, disabling, and removing accounts | Onboarding checklist (establish); access request workflow (activate); role modification via issues (modify); offboarding within 24/4 hours (disable/remove); quarterly reviews; service account inventory |
| **AC-2(1)** | Employ automated mechanisms to support management of system accounts | GitLab group MFA enforcement; automatic session expiry; access token expiry dates; membership expiry dates |
| **AC-2(2)** | Automatically disable temporary and emergency accounts after defined time period | Break glass access: 48-hour hard maximum with mandatory manual revocation; contractor and client access: expiry dates required |
| **AC-2(3)** | Disable accounts when not needed for 90 days | Monthly inactive account audit identifies users with no activity in 90+ days; documented removal or justification required |
| **AC-3** | Enforce approved authorizations for logical access | Role-based access controls; protected branch rules; project and group visibility settings; External User flags; service account scope restrictions |
| **AC-5** | Implement separation of duties through assigned access authorizations | Segregation of duties matrix; requestor cannot approve own request; conflict rules documented; access reviewer should not be sole grantor |
| **AC-6** | Employ least privilege | Minimum role, minimum scope, minimum duration; role selection guide; Owner limited to 2 administrators; service account minimum scope |
| **AC-6(1)** | Explicitly authorize access to security-relevant information and functions | Owner role audit; break glass procedure; protected branch management restricted to Maintainer+; admin panel access restricted to Owner |
| **AC-6(5)** | Restrict privileged accounts to specific personnel | Owner limited to maximum 2; Maintainer grants for clients require platform admin sign-off; monthly privileged account review |
| **AC-7** | Enforce limit of consecutive invalid logon attempts; automatic lockout | GitLab account lockout after failed attempts; login monitoring via audit events; session management policy |
| **AU-2** | Identify events that the system must audit | Access logging section defines all logged event categories: authentication, member management, token lifecycle, permission changes, administrative actions, SSH key management |
| **AU-6** | Review and analyze audit records for inappropriate or unusual activity | Quarterly access reviews analyze member lists; monthly privileged account reviews; monthly inactive account audits; break glass post-incident reviews; incident response procedure |
| **AU-11** | Retain audit records for defined period | Retention schedule: 1-year minimum for most logs; 3-year for member management and admin events; 6-year for HIPAA-scoped; 5-year for ITAR-scoped |
| **IA-2** | Uniquely identify and authenticate organizational users | Unique GitLab accounts; no shared accounts (prohibited action); MFA required; Zitadel OIDC SSO |
| **IA-2(1)** | Implement MFA for access to privileged accounts | MFA required for all roles; hardware security keys required for Owner; recommended for Maintainer |
| **IA-2(2)** | Implement MFA for access to non-privileged accounts | MFA enforced at group level for all roles including Guest and Reporter |
| **IA-5** | Manage system authenticators | PAT policy; SSH key management; service account credential rotation (annual minimum, 90-day for third-party API keys); offboarding credential revocation; token scope restrictions |
| **IA-5(1)** | For password-based authentication, enforce defined composition and complexity | Managed via Zitadel identity provider policy; platform enforces MFA as additional factor |
| **PS-4** | Upon termination, disable access within defined timeframe | Offboarding checklist: 24-hour standard, 4-hour involuntary; account blocking; credential rotation; cross-tenant verification; evidence preservation |
| **PS-5** | Review and confirm ongoing operational need when personnel are reassigned | Access modification requires new access request issue; quarterly reviews validate role appropriateness against current assignment |

**FedRAMP-specific parameters**:
| Program | Key Parameter Differences |
|---------|---------------------------|
| FedRAMP Moderate | AC-2: review accounts every 30 days (met by monthly privileged reviews); AC-7: 3 consecutive invalid attempts (configure in Zitadel); AU-11: 3-year minimum retention (met) |
| FedRAMP High | All Moderate parameters plus: AC-2(4) automated audit; AC-6(10) prohibit non-privileged from privileged functions; IA-2(12) PIV authentication acceptance (requires Zitadel config) |
| StateRAMP | Identical to FedRAMP Moderate |
| TX-RAMP Level 2 | Aligned with FedRAMP Moderate; Texas-specific data residency requirements may apply |
| IL-RAMP Moderate | Aligned with FedRAMP Moderate; Illinois-specific privacy addendum may apply |

</details>

<details>
<summary><strong>PCI DSS 4.0 (Payment System Engagements)</strong></summary>

Applies when the platform is used for engagements involving cardholder data environments (CDE).

| Requirement | Description | How This Policy Satisfies It |
|-------------|-------------|------------------------------|
| **7.1** | Processes for restricting access are defined and understood | This documented policy; role definitions; prohibited actions; version control and communication of changes |
| **7.2.1** | Access is appropriately defined and assigned | Role-based access matrix; five defined levels with explicit capabilities and restrictions; service account types with defined scopes |
| **7.2.2** | Access is assigned based on job classification and function | Role selection guide maps job functions to minimum roles; client access tiers map engagement types to maximum permissions |
| **7.2.3** | Required privileges are approved by authorized personnel | Access request issue workflow; approval authority defined per tier; break glass two-person approval |
| **7.2.4** | Access control systems are configured for least privileges | Quarterly access reviews (exceeds requirement); monthly privileged account reviews; monthly inactive account audits |
| **7.2.5** | Access is managed with defined assignment and revocation | Service account policy; human owner for every service account; decommissioning on project closure |
| **7.2.5.1** | Access by third parties is managed | Third-party access section; sponsor requirement; monthly review; legal agreement prerequisite |
| **7.3.1** | Access is managed via established process | Access request issue workflow; onboarding checklist; offboarding checklist; break glass procedure; escalation table |
| **7.3.2** | Access reviews confirm all accounts and privileges are valid | Quarterly access reviews with documented artifacts; removal of users failing any check |
| **7.3.3** | Inactive accounts are removed or disabled within 90 days | Monthly inactive account audit; accounts with no activity in 90+ days flagged and actioned |
| **8.1.1** | All users are assigned unique IDs before access | Unique GitLab accounts mandatory; shared/generic accounts prohibited; service accounts individually tracked |
| **8.1.2** | Shared, group, or generic IDs are not used | Prohibited action: shared accounts; service accounts have individual identities and human owners |
| **8.2.1** | MFA for all access into the CDE | MFA enforced at group level; hardware security keys for privileged roles |
| **8.2.2** | MFA for remote network access | MFA via Zitadel OIDC SSO; Cloudflare WARP for remote access; session binding to IP |
| **8.3.1** | All user access authenticated with at least one factor | Zitadel OIDC SSO with MFA; token-based authentication for service accounts; SSH key authentication |
| **8.3.4** | Invalid authentication attempts are limited | GitLab account lockout after repeated failures; login attempt monitoring via audit events |
| **8.3.5** | Passwords/passphrases meet minimum complexity | Managed via Zitadel identity provider password policy |
| **8.3.6** | Passwords changed every 90 days if sole factor | MFA is required (passwords are never the sole factor); service account credentials rotated per schedule |
| **8.3.9** | Application/system account passwords changed periodically | Service account credential rotation: annual minimum; 90-day for third-party API keys |
| **8.6.1** | System/application accounts managed based on least privilege | Service account policy: minimum scope, human owner, rotation schedule, quarterly inventory reconciliation |
| **8.6.2** | Passwords for interactive logins not hard-coded | Prohibited action: storing tokens/credentials in repositories; credentials stored as masked CI/CD variables or in secrets vault |

</details>

<details>
<summary><strong>CIS Controls v8</strong></summary>

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **5.1** | Establish and Maintain an Inventory of Accounts | GitLab admin user list; service account inventory in `platform/service-accounts`; quarterly reconciliation |
| **5.2** | Use Unique Passwords | Unique accounts (no shared credentials); PAT policy (no PAT reuse); one token per purpose for service accounts |
| **5.3** | Disable Dormant Accounts | Monthly audit flags accounts with 90+ days of inactivity; flagged accounts are removed or justified |
| **5.4** | Restrict Administrator Privileges to Dedicated Accounts | Owner role limited to 2 platform administrators; Owner used only for platform administration |
| **5.5** | Establish and Maintain an Inventory of Service Accounts | Service account inventory with purpose, owner, scope, credential type, next rotation date; quarterly reconciliation |
| **5.6** | Centralize Account Management | Zitadel OIDC SSO; GitLab admin panel; centralized access request workflow via `platform/access-requests` |
| **6.1** | Establish an Access Granting Process | Access request issue workflow; onboarding checklist; approval authority per tier; all grants documented |
| **6.2** | Establish an Access Revoking Process | Offboarding checklist with 24-hour/4-hour SLA; break glass revocation; engagement-end closure verification |
| **6.3** | Require MFA for Externally-Exposed Applications | MFA enforced at group level for all users; GitLab is externally accessible; Zitadel OIDC provides MFA |
| **6.4** | Require MFA for Remote Network Access | Zitadel OIDC SSO with MFA; Cloudflare WARP for remote access |
| **6.5** | Require MFA for Administrative Access | MFA required for all roles; hardware security keys required for Owner; re-authentication for sensitive admin actions |
| **6.6** | Establish and Maintain an Inventory of Auth Systems | Zitadel (OIDC SSO), GitLab (RBAC), Cloudflare (Zero Trust) documented; service account inventory tracks credential types |
| **6.7** | Centralize Access Control | Zitadel OIDC SSO for authentication; GitLab RBAC for authorization; centralized access request and review processes |
| **6.8** | Define and Maintain Role-Based Access Control | Five-role matrix with explicit capabilities; role selection guide; client access tiers; third-party categories; segregation of duties matrix |

</details>

<details>
<summary><strong>CMMC 2.0 (Department of Defense Clients)</strong></summary>

Applies to engagements supporting Department of Defense contracts requiring CUI protection.

| Practice | Level | Requirement | How This Policy Satisfies It |
|----------|-------|-------------|------------------------------|
| **AC.L1-3.1.1** | L1 | Limit system access to authorized users | Role-based access matrix; onboarding checklist; access request workflow; External User flag |
| **AC.L1-3.1.2** | L1 | Limit access to authorized transaction types | Role definitions with explicit capabilities and restrictions; protected branch rules; prohibited actions |
| **AC.L1-3.1.20** | L1 | Verify and control connections to external systems | External User flag; client access tiers; third-party access policy; group isolation |
| **AC.L2-3.1.3** | L2 | Control the flow of CUI | Project-level scoping; group hierarchy for tenant isolation; visibility restrictions |
| **AC.L2-3.1.4** | L2 | Separate duties to reduce risk | Segregation of duties matrix; requestor cannot approve own request |
| **AC.L2-3.1.5** | L2 | Employ least privilege | Minimum role, scope, duration; role selection guide; Owner limited to 2 |
| **AC.L2-3.1.6** | L2 | Use non-privileged accounts for non-security functions | Owner reserved for platform administration only |
| **AC.L2-3.1.7** | L2 | Prevent non-privileged users from executing privileged functions | Role matrix restricts by level; admin panel restricted to Owner |
| **AC.L2-3.1.11** | L2 | Terminate sessions after defined period | Session timeouts by role; idle and absolute timeouts; concurrent session limits |
| **AC.L2-3.1.12** | L2 | Monitor and control remote access | Cloudflare WARP; session binding to IP; PAW requirements; audit logging |
| **AC.L2-3.1.13** | L2 | Employ cryptographic mechanisms for remote access | TLS enforced; Cloudflare tunnel encryption; SSH for git operations |
| **AC.L2-3.1.22** | L2 | Control information on publicly accessible systems | Prohibited: changing visibility to Internal or Public; default is Private |
| **IA.L1-3.5.1** | L1 | Identify system users, processes, and devices | Unique GitLab accounts; service account inventory; no shared accounts |
| **IA.L1-3.5.2** | L1 | Authenticate identities before allowing access | MFA via Zitadel OIDC; session management with re-authentication |
| **IA.L2-3.5.3** | L2 | Use MFA for privileged accounts | MFA required for all; hardware keys required for Owner |
| **IA.L2-3.5.4** | L2 | Employ replay-resistant authentication | Zitadel OIDC with PKCE; TOTP (time-based); FIDO2/WebAuthn |
| **IA.L2-3.5.7** | L2 | Enforce minimum password complexity | Managed via Zitadel identity provider policy |
| **IA.L2-3.5.8** | L2 | Prohibit password reuse | Managed via Zitadel password history enforcement |
| **IA.L2-3.5.9** | L2 | Allow temporary passwords with immediate change | Managed via Zitadel (force change on first login) |
| **IA.L2-3.5.10** | L2 | Store and transmit only cryptographically-protected passwords | Zitadel uses bcrypt/scrypt; TLS for all transmission |
| **IA.L2-3.5.11** | L2 | Obscure authentication feedback | Generic "authentication failed" message; no username/password hints |

</details>

<details>
<summary><strong>CJIS Security Policy (Criminal Justice Information)</strong></summary>

Applies to engagements involving criminal justice information (CJI) for law enforcement and criminal justice entities.

| CJIS Section | Requirement | How This Policy Satisfies It |
|--------------|-------------|------------------------------|
| **5.4** -- Auditing and Accountability | Implement audit and accountability controls for CJI access | GitLab audit events capture all access-related actions; CJIS-scoped logs retained 3 years; quarterly access reviews with documented artifacts |
| **5.4.1** -- Auditable Events | Log successful/failed logins, permission changes, account management | Access logging covers authentication, member management, token lifecycle, permission changes, administrative events |
| **5.4.6** -- Audit Record Retention | Retain audit records per CJIS policy | CJIS-scoped project events retained 3 years minimum |
| **5.5** -- Access Control | Control access to CJI based on security policies | Role-based access matrix; least privilege; client access tiers; External User flag; segregation of duties |
| **5.5.2** -- Access Control Mechanisms | Implement logical access control mechanisms | MFA enforced; Zitadel OIDC SSO; session management with role-based timeouts; protected branch rules |
| **5.5.2.1** -- Least Privilege | Follow least privilege for CJI access | Minimum role, scope, duration; role selection guide; Owner limited to 2 |
| **5.5.6** -- Remote Access | Secure remote access to CJI | Cloudflare WARP required; session binding to IP; PAW requirements; TLS enforced |
| **5.6** -- Identification and Authentication | Identify and authenticate all CJI users | Unique accounts; no shared accounts; MFA required; hardware keys for Owner |
| **5.6.1** -- Identification Procedures | Uniquely identify each person accessing CJI | Unique user IDs; prohibited: shared/generic accounts; identity verified during onboarding |
| **5.6.2** -- Authentication Procedures | Authentication mechanisms must meet CJIS requirements | MFA enforced; TOTP, WebAuthn, FIDO2 supported; hardware keys for privileged roles |
| **5.6.2.2** -- Advanced Authentication | Advanced authentication required for CJI access | MFA with hardware key recommended for all CJIS users; required for Maintainer+ on CJIS projects |
| **5.6.3** -- Personnel Security | Personnel with CJI access must undergo security screening | CJIS screening required in onboarding; screening status verified in monthly reviews |

</details>

<details>
<summary><strong>ITAR (International Traffic in Arms Regulations)</strong></summary>

Applies to engagements involving defense articles, defense services, or technical data on the USML.

| ITAR Requirement | Reference | How This Policy Satisfies It |
|------------------|-----------|------------------------------|
| **US Persons Only** | 22 CFR 120.62, 125.1 | ITAR-scoped projects restricted to verified US persons; foreign nationals prohibited without State Department license; US person status verified during onboarding, re-verified annually |
| **Foreign National Prohibition** | 22 CFR 127.1 | Prohibited action: granting non-US person access to ITAR projects; External User flag and group isolation prevent unauthorized discovery; violation triggers immediate revocation and DDTC notification |
| **Access Controls** | 22 CFR 120.54 | Dedicated ITAR groups with strict membership; project-level scoping; role-based access; tenant isolation |
| **Record Keeping** | 22 CFR 122.5 | ITAR-scoped audit events retained 5 years; US person verification documentation retained; access review artifacts preserved |
| **Violation Reporting** | 22 CFR 127.12 | Unauthorized disclosure triggers immediate incident response; DDTC voluntary disclosure within 48 hours; Platform Admin coordinates |
| **Employee Screening** | 22 CFR 120.62 | US person verification during onboarding; citizenship/residency documentation retained; annual re-verification |

ITAR violations carry severe penalties including criminal prosecution and debarment. The US person restriction cannot be waived without a State Department license.

</details>

<details>
<summary><strong>GDPR (General Data Protection Regulation)</strong></summary>

Applies to engagements involving personal data of EU/EEA data subjects.

| GDPR Article | Requirement | How This Policy Satisfies It |
|--------------|-------------|------------------------------|
| **Art. 5(1)(b)** -- Purpose Limitation | Personal data collected for specified purposes only | Prohibited action: processing beyond documented purpose; access scoped to specific engagement projects |
| **Art. 5(1)(c)** -- Data Minimization | Data must be adequate, relevant, and limited to what is necessary | Least privilege: minimum role, scope, duration; access reviews remove unnecessary access |
| **Art. 5(1)(e)** -- Storage Limitation | Data kept in identifiable form only as long as necessary | Offboarding within 24 hours of engagement end; prohibited: retaining access after engagement ends |
| **Art. 5(1)(f)** -- Integrity and Confidentiality | Appropriate security measures for personal data | MFA; session management; PAW requirements; tenant isolation; audit logging; incident response |
| **Art. 5(2)** -- Accountability | Controller must demonstrate compliance | GDPR-scoped audit events retained processing duration + 3 years; access request issues document all grants/revocations |
| **Art. 25** -- Data Protection by Design and Default | Implement appropriate technical and organizational measures | External User flags (default isolation); Private visibility default; MFA enforcement; role-based access as default |
| **Art. 32** -- Security of Processing | Implement appropriate security measures | Role-based access; encryption (TLS, disk); access logging; incident response; regular reviews; service account governance |
| **Art. 33** -- Breach Notification | Notify supervisory authority within 72 hours | Incident response includes 72-hour notification assessment; critical violations trigger immediate response |

</details>

<details>
<summary><strong>CCPA/CPRA (California Consumer Privacy Act)</strong></summary>

Applies to engagements involving personal information of California consumers.

| Requirement | Reference | How This Policy Satisfies It |
|-------------|-----------|------------------------------|
| **Right to Know** | Sec. 1798.100 | Access logging tracks what was accessed, by whom, when; access request issues document scope and purpose |
| **Right to Deletion** | Sec. 1798.105 | GDPR/CCPA offboarding considerations; deletion process documented; Platform Admin coordinates |
| **Reasonable Security** | Sec. 1798.150 | Role-based access; MFA; session management; PAW requirements; service account governance; quarterly reviews; incident response -- collectively constitute reasonable security |
| **Service Provider Obligations** | Sec. 1798.100(d) | Third-party and client access governed by legal agreements; access scoped to engagement purpose; access revoked at engagement end |
| **Data Minimization** | CPRA Sec. 1798.100(c) | Least privilege applied to data access; minimum role, scope, duration |

</details>

<details>
<summary><strong>Cross-Framework Control Mapping Matrix</strong></summary>

| Policy Section | SOC 2 | ISO 27001 | NIST CSF 2.0 | NIST 800-53 | HIPAA | PCI DSS 4.0 | CIS v8 | CMMC 2.0 | FedRAMP | CJIS | ITAR | GDPR | CCPA |
|---------------|-------|-----------|--------------|-------------|-------|-------------|--------|----------|---------|------|------|------|------|
| Role Definitions | CC6.1 | A.5.15, A.8.3 | PR.AA-05 | AC-3, AC-6 | 164.312(a)(1) | 7.2.1 | 6.8 | AC.L1-3.1.2 | AC-3, AC-6 | 5.5 | -- | Art. 32 | 1798.150 |
| Least Privilege | CC6.1 | A.5.15 | PR.AA-05 | AC-6 | 164.308(a)(4) | 7.2.2, 7.2.4 | 6.8 | AC.L2-3.1.5 | AC-6 | 5.5.2.1 | -- | Art. 5(1)(c), 25 | 1798.100(c) |
| Client Access Tiers | CC6.6 | A.8.3 | PR.AA-05 | AC-3 | 164.308(a)(4)(ii)(B) | 7.2.5.1 | 6.8 | AC.L1-3.1.1 | AC-3 | 5.5 | 22 CFR 125.1 | Art. 25 | 1798.100(d) |
| Third-Party Access | CC6.6 | A.5.18 | PR.AA-05 | AC-2, PS-5 | 164.314(a)(1) | 7.2.5.1 | 6.1 | AC.L1-3.1.20 | AC-2 | 5.5 | 22 CFR 120.62 | Art. 32 | 1798.100(d) |
| Service Accounts | CC6.1 | A.5.16, A.5.17 | PR.AA-01 | IA-5, AC-6 | 164.312(a)(2)(i) | 8.6.1, 8.6.2 | 5.5 | IA.L1-3.5.1 | IA-5 | 5.6 | -- | Art. 32 | 1798.150 |
| Onboarding | CC6.2 | A.5.18 | PR.AA-02 | AC-2, IA-2 | 164.308(a)(3)(i) | 7.3.1, 8.1.1 | 6.1 | AC.L1-3.1.1 | AC-2 | 5.6.3 | 22 CFR 120.62 | Art. 32 | 1798.150 |
| Offboarding | CC6.3 | A.5.18 | PR.AA-05 | PS-4, AC-2 | 164.308(a)(3)(ii)(C) | 7.3.2, 7.3.3 | 6.2 | AC.L2-3.1.5 | PS-4 | 5.5 | 22 CFR 122.5 | Art. 5(1)(e) | 1798.105 |
| Access Reviews | CC6.3, CC7.2 | A.5.18 | PR.AA-05 | AC-2, AU-6 | 164.308(a)(4)(ii)(C) | 7.2.4 | 5.1 | AC.L2-3.1.5 | AC-2 | 5.4 | -- | Art. 5(2) | 1798.150 |
| Break Glass | CC6.1 | A.8.2 | PR.AA-05 | AC-2(2), AC-6(1) | 164.312(a)(2)(ii) | 7.3.1 | 5.4 | AC.L2-3.1.7 | AC-2(2) | 5.5 | -- | Art. 32 | 1798.150 |
| Session Management | CC6.1 | A.8.5 | PR.AA-03 | AC-7, AC-2(1) | 164.312(a)(2)(iii) | 8.3.4 | -- | AC.L2-3.1.11 | AC-7 | 5.5.2 | -- | Art. 32 | 1798.150 |
| PAW Requirements | CC6.1 | A.8.2, A.8.5 | PR.AA-06 | AC-6(1) | 164.312(a)(2)(iv) | -- | -- | AC.L2-3.1.12 | AC-6(1) | 5.5.6 | -- | Art. 32 | 1798.150 |
| Segregation of Duties | CC6.1 | A.5.15 | PR.AA-05 | AC-5 | 164.308(a)(3) | 7.2.3 | 6.8 | AC.L2-3.1.4 | AC-5 | -- | -- | Art. 32 | 1798.150 |
| Access Logging | CC7.1 | A.8.5 | PR.AA-05 | AU-2, AU-6, AU-11 | 164.312(b) | 10.7 | 6.6 | AC.L2-3.1.12 | AU-2 | 5.4 | 22 CFR 122.5 | Art. 5(2) | 1798.150 |
| Prohibited Actions | CC6.1 | A.5.10 | PR.AA-05 | AC-3, IA-5 | 164.312(d) | 8.1.2, 8.6.2 | 5.2 | AC.L1-3.1.2 | AC-3 | 5.5 | 22 CFR 127.1 | Art. 5(1)(b,f) | 1798.100 |
| Incident Response | CC7.2 | A.5.18 | -- | AU-6 | 164.308(a)(6) | 12.10 | 6.2 | AC.L2-3.1.7 | AU-6 | 5.4 | 22 CFR 127.12 | Art. 33 | 1798.150 |
| MFA | CC6.1 | A.8.5 | PR.AA-03 | IA-2(1), IA-2(2) | 164.312(d) | 8.2.1, 8.2.2 | 6.3, 6.4, 6.5 | IA.L2-3.5.3 | IA-2(1,2) | 5.6.2 | -- | Art. 32 | 1798.150 |
| Unique IDs | CC6.2 | A.5.16 | PR.AA-01 | IA-2 | 164.312(a)(2)(i) | 8.1.1, 8.1.2 | 5.1 | IA.L1-3.5.1 | IA-2 | 5.6.1 | -- | Art. 5(1)(f) | 1798.150 |

</details>

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Policy ID** | POL-001 |
| **Version** | 2.0 |
| **Effective Date** | 2026-03-27 |
| **Next Review** | 2026-06-27 |
| **Classification** | Internal |

---

*Policy POL-001 v2.0 -- Effective 2026-03-27 -- Approved by: Wakeem Williams, Platform Administrator and CEO*
*Next scheduled review: 2026-06-27*
*Classification: Internal*
