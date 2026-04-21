> **How to deploy**: Admin Area > Appearance > Member guidelines — paste the content below this line into that field and save.
> This text renders above the member table on any group or project Members page, visible only to Maintainers and Owners.

---

# Member Access Policy — Helix Stax Platform

| | |
|---|---|
| **Policy Number** | HS-AC-001 |
| **Version** | 2.0 |
| **Effective Date** | 2026-03-26 |
| **Classification** | Internal — Compliance Sensitive |
| **Approved By** | Wakeem Williams, Platform Administrator |
| **Next Review** | 2026-06-27 (quarterly) |
| **Supersedes** | HS-AC-001 v1.0 (2026-03-26) |

> This policy is **binding operational policy** for all access grants on the Helix Stax GitLab platform.
> Helix Stax provides compliance-focused IT consulting. Every access decision is a compliance decision.
> Questions or access requests: open an issue in the `platform/access-requests` project.
> Violations of this policy are subject to the [Incident Response for Access Violations](#incident-response-for-access-violations) procedure.

---

## Table of Contents

1. [Definitions and Glossary](#definitions-and-glossary)
2. [Role Definitions](#role-definitions)
3. [Principle of Least Privilege](#principle-of-least-privilege)
4. [Client Access Tiers](#client-access-tiers)
5. [Third-Party Access](#third-party-access-vendors-contractors-auditors)
6. [Service Account Policy](#service-account-policy)
7. [Onboarding Checklist](#onboarding-checklist)
8. [Offboarding Checklist](#offboarding-checklist)
9. [Access Review Schedule](#access-review-schedule)
10. [Emergency Access (Break Glass) Procedure](#emergency-access-break-glass-procedure)
11. [Session Management Policy](#session-management-policy)
12. [Privileged Access Workstation Requirements](#privileged-access-workstation-requirements)
13. [Segregation of Duties Matrix](#segregation-of-duties-matrix)
14. [Access Logging and Evidence](#access-logging-and-evidence)
15. [Prohibited Actions](#prohibited-actions)
16. [Incident Response for Access Violations](#incident-response-for-access-violations)
17. [Escalation — Access Requests](#escalation--access-requests)
18. [Policy Review and Update Schedule](#policy-review-and-update-schedule)
19. [Compliance Framework Mapping](#compliance-framework-mapping)

---

## Definitions and Glossary

| Term | Definition |
|------|-----------|
| **Access Grant** | A specific combination of identity + role + scope + duration assigned to a user or service account on the GitLab platform. |
| **BAA** | Business Associate Agreement — a HIPAA-required contract between a covered entity and a business associate that establishes permitted uses and disclosures of PHI. |
| **Break Glass** | Emergency procedure for obtaining elevated access when normal approval channels are unavailable. All break glass events are audited. |
| **CDE** | Cardholder Data Environment — systems that store, process, or transmit payment card data, subject to PCI DSS. |
| **Client** | An external organization engaged under a consulting contract. All client users are flagged as External Users. |
| **ePHI** | Electronic Protected Health Information — individually identifiable health information transmitted or maintained electronically, protected under HIPAA. |
| **External User** | A GitLab flag that restricts visibility to only projects and groups where the user is an explicit member. Prevents cross-tenant data leakage. |
| **Group** | A GitLab organizational unit containing one or more projects. Used for client isolation and team structure. |
| **MFA** | Multi-Factor Authentication — a second verification factor (TOTP, WebAuthn, or FIDO2) required in addition to the primary password. |
| **PAT** | Personal Access Token — a user-scoped API credential. Must not be used for automation; use Group or Project tokens instead. |
| **PHI** | Protected Health Information — any individually identifiable health information held or transmitted by a covered entity or business associate. |
| **PII** | Personally Identifiable Information — data that can identify an individual, directly or indirectly. |
| **Platform Administrator** | An individual holding the Owner role with explicit authority to manage platform-wide settings. Maximum 2 at any time. |
| **Privilege** | A specific permission or capability granted to a user through their assigned role. |
| **Project** | A GitLab repository with its associated CI/CD, issues, and settings. The smallest scope for access grants. |
| **Role** | A named set of permissions (Guest, Reporter, Developer, Maintainer, Owner) assigned to a user within a project or group. |
| **Scope** | The boundary of an access grant — either a specific project or a group (which inherits to all projects within it). |
| **Service Account** | A non-human identity used for CI/CD pipelines, API integrations, or automated processes. Distinct from user accounts. |
| **SSO** | Single Sign-On — authentication via Zitadel OIDC, the platform's identity provider. |
| **Tenant** | A logically isolated client environment on the platform, enforced through group hierarchy and External User flags. |
| **Workstation** | The physical or virtual device from which a user administers member access. Subject to security requirements for Maintainer+ roles. |

---

## Role Definitions

Assign the **lowest role** that enables the person to do their job. Elevating a role is easy. The damage from over-privileged access is not.

| Role | What They Can Do | What They Cannot Do |
|------|-----------------|---------------------|
| **Guest** | View code, clone repos, view pipelines, view issues, comment on merge requests | Push code, create branches, run pipelines, modify any settings |
| **Reporter** | Everything Guest can do, plus: create/close issues, view CI artifacts, configure webhooks | Push code, create merge requests, manage any settings |
| **Developer** | Everything Reporter can do, plus: push to non-protected branches, create merge requests, run pipelines, push/delete container images | Manage project/member settings, push to protected branches (unless branch rules allow), delete projects |
| **Maintainer** | Everything Developer can do, plus: manage protected branches, manage CI/CD settings, add/remove members up to Maintainer level, manage runners, rename/archive projects | Delete projects or groups, change visibility level, share project with other groups, force-push any branch |
| **Owner** | Full control, including: delete projects/groups, change visibility, transfer projects, force-push any branch | Nothing — Owner is unrestricted. Assign with extreme caution. |

> **Owner is not a default for senior staff.** Owner is reserved for designated platform administrators (maximum 2 at any time) and is audited quarterly.

### Role-to-Compliance Mapping

Each role carries specific compliance implications:

| Role | Data Access Level | Audit Frequency | MFA Required | Session Timeout |
|------|-------------------|-----------------|--------------|-----------------|
| Guest | Read-only, scoped | Quarterly | Yes | 12 hours |
| Reporter | Read + issue management | Quarterly | Yes | 12 hours |
| Developer | Read + write (non-protected) | Quarterly | Yes | 8 hours |
| Maintainer | Read + write + member management | Monthly | Yes (hardware key recommended) | 4 hours |
| Owner | Unrestricted | Monthly | Yes (hardware key required) | 2 hours |

---

## Principle of Least Privilege

Every access grant must satisfy all three conditions before approval:

1. **Minimum role**: Assign the lowest role that allows the person to complete their specific task.
2. **Minimum scope**: Assign at the project level when a single project is needed. Assign at the group level only when the person needs access to multiple projects within that group.
3. **Minimum duration**: Assign an expiry date for all non-permanent members. Permanent membership is for full-time Helix Stax team members only.

### Practical Role Selection Guide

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

---

## Client Access Tiers

All client users **must** be flagged as External Users in the admin panel. This is the primary tenant isolation control. It prevents clients from discovering other clients' work, which is both a confidentiality obligation and a compliance requirement.

| Tier | Role | Who Gets It | Approval Required | HIPAA Relevance |
|------|------|------------|-------------------|-----------------|
| **Read-Only Stakeholder** | Reporter + External | Client executives, project sponsors, auditors | Account owner or project lead | BAA must be signed before granting access to any project containing ePHI |
| **Active Collaborator** | Developer + External | Client engineers contributing to deliverables | Account owner + internal Maintainer | BAA required; access scoped to specific project only |
| **Client Technical Lead** | Maintainer + External | Senior client contact managing their own team | Account owner + platform admin sign-off | BAA required; member management actions logged and reviewed monthly |
| **Client Admin** | Owner | **Never granted to clients** | N/A | N/A |

> **Maintainer grants for clients are exceptional.** A client Maintainer can add new members up to their own role level. Only approve this tier when the engagement explicitly requires client-side team management, and scope it to their project only — never to the top-level client group.

### Client Access for HIPAA-Covered Engagements

When a client engagement involves ePHI:

- [ ] Business Associate Agreement (BAA) executed before any access is granted
- [ ] Client users provisioned to a dedicated group (never co-mingled with non-HIPAA projects)
- [ ] Group-level MFA enforcement enabled (TOTP minimum; hardware key recommended)
- [ ] Audit logging confirmed active for the group
- [ ] Access review frequency increased to monthly for all members
- [ ] All client user activity logged and retained for minimum 6 years per HIPAA requirements

---

## Third-Party Access (Vendors, Contractors, Auditors)

Third-party access is distinct from client access. Third parties support Helix Stax operations rather than receiving consulting deliverables.

### Third-Party Categories

| Category | Typical Role | Maximum Duration | Approval Authority | Special Requirements |
|----------|-------------|------------------|-------------------|---------------------|
| **Vendor (integration support)** | Reporter or Developer + External | Duration of SOW | Platform Admin | NDA signed; scoped to integration-specific project only |
| **Contractor (augmenting internal team)** | Developer + External | Contract duration | Hiring manager + Platform Admin | NDA signed; background check per engagement terms |
| **Compliance Auditor** | Guest or Reporter + External | Audit window (max 30 days) | Platform Admin | Read-only access; no write permissions under any circumstances |
| **Penetration Tester** | Developer + External | Test window (max 14 days) | Platform Admin + engagement lead | Isolated project/group; rules of engagement documented |
| **Legal Counsel** | Guest + External | Matter duration | Platform Admin | Read-only; scoped to specific matter-related project |

### Third-Party Onboarding Requirements

- [ ] Appropriate legal agreement executed (NDA, SOW, engagement letter, or BAA as applicable)
- [ ] Identity verified against the contracting organization's employee directory or professional credentials
- [ ] External User flag set
- [ ] MFA enforced
- [ ] Expiry date set (hard limit — no indefinite third-party access)
- [ ] Access request issue created and linked
- [ ] Sponsor identified (internal Helix Stax employee responsible for this third party's access)

### Third-Party Review

All third-party access is reviewed monthly by the Platform Administrator. Any third party whose legal agreement has expired is removed within 24 hours, regardless of whether a renewal is in progress.

---

## Service Account Policy

Service accounts are non-human identities used for CI/CD pipelines, API integrations, and automated processes. They are subject to stricter controls than user accounts because they operate without human oversight.

### Service Account Types

| Type | Use Case | Credential | Maximum Lifespan | Owner |
|------|----------|-----------|------------------|-------|
| **Group Access Token** | Cross-project automation within a group | Token (scoped to group) | 365 days | Group Maintainer |
| **Project Access Token** | Project-specific CI/CD pipelines | Token (scoped to project) | 365 days | Project Maintainer |
| **Deploy Token** | Read-only container registry or package registry access | Token (scoped to project) | 365 days | Project Maintainer |
| **CI/CD Variable (masked)** | Pipeline secrets (API keys, credentials) | Encrypted variable | Rotated every 90 days | Project Maintainer |
| **SSH Deploy Key** | Automated git clone/pull operations | SSH key pair | 365 days (rotated annually) | Project Maintainer |

### Service Account Rules

1. **No personal access tokens for automation.** If a PAT is being used in a pipeline, replace it with a Group or Project token immediately.
2. **Every service account has a human owner.** The owner is responsible for rotation, monitoring, and decommissioning.
3. **Minimum scope, always.** A service account for reading container images gets `read_registry` scope — not `api` scope.
4. **Rotation schedule is mandatory.** All service account credentials are rotated at least annually. CI/CD variables containing third-party API keys are rotated every 90 days.
5. **Inventory maintained.** A current inventory of all service accounts, their purpose, owner, and next rotation date is maintained in the `platform/service-accounts` project.
6. **No shared credentials.** Each pipeline or integration gets its own token. One token per purpose.
7. **Decommission on project closure.** When a project is archived or deleted, all associated service account credentials are revoked within 24 hours.

### Service Account Audit

| Review | Frequency | Owner | Artifact |
|--------|-----------|-------|----------|
| Service account inventory reconciliation | Quarterly | Platform Admin | Inventory export with validation notes |
| Credential rotation compliance | Monthly | Project Maintainers | Rotation log in `platform/service-accounts` |
| Unused token detection | Monthly | Platform Admin | Tokens with no activity in 90+ days flagged for removal |

---

## Onboarding Checklist

Complete every item before granting access. Do not grant access and follow up later.

### For Human Users

- [ ] **Identity verified** — user email matches a known corporate or client domain
- [ ] **Engagement confirmed** — active project, contract, or employment exists for this person
- [ ] **Legal agreements signed** — NDA, BAA, or other required agreements executed as applicable
- [ ] **Role determined** — using the selection guide above; documented in the access request issue
- [ ] **Scope confirmed** — group-level vs project-level assignment justified in the access request
- [ ] **External User flag set** — required for all non-Helix Stax staff
- [ ] **MFA enforced** — group MFA enforcement is enabled on the target group; user has enrolled
- [ ] **Expiry date set** — required for contractors, client users, third parties, and temporary access
- [ ] **Unique user ID confirmed** — user has their own account; no shared or generic accounts permitted
- [ ] **Access request issue linked** — issue number recorded in the membership note field
- [ ] **User notified** — welcome message sent with link to project-specific onboarding docs
- [ ] **Security awareness acknowledged** — user has reviewed and accepted the acceptable use terms (for engagements handling ePHI or CDE, additional training confirmation required)

### For Service Accounts

- [ ] **Purpose documented** — what the service account does and why a human account cannot be used
- [ ] **Human owner assigned** — name and contact for the person responsible for this service account
- [ ] **Minimum scope confirmed** — only the required permissions are granted
- [ ] **Credential stored securely** — token stored as a masked CI/CD variable or in the secrets vault; never in code
- [ ] **Rotation date set** — next rotation date documented in the service account inventory
- [ ] **Access request issue linked** — same audit trail requirement as human users

---

## Offboarding Checklist

Complete within **24 hours** of notification that a person's access should end (role change, contract end, termination, or client engagement closure). For involuntary terminations, complete within **4 hours**.

### For Human Users

- [ ] **Remove from all projects and groups** — use the admin user membership view to confirm full removal
- [ ] **Revoke personal access tokens** — check Admin > Users > [user] > Access Tokens
- [ ] **Revoke impersonation tokens** — check Admin > Users > [user] > Impersonation Tokens
- [ ] **Rotate shared credentials** — rotate any group/project access tokens the user had access to
- [ ] **Rotate SSH keys** — revoke and regenerate any SSH keys associated with this user's service account work
- [ ] **Verify CI/CD pipelines** — confirm no pipeline references this user's credentials
- [ ] **Block user account** — for terminated employees and completed engagements, block the account (do not delete — deletion destroys audit trail)
- [ ] **Document removal** — update the original access request issue with removal date, reason, and actions taken; close the issue
- [ ] **Cross-tenant verification** — for client offboarding, confirm no residual access exists to any other client group
- [ ] **Notify stakeholders** — inform the user's manager or engagement lead that access has been revoked
- [ ] **Evidence preserved** — screenshot or export of the membership page before and after removal, attached to the issue

### For Service Accounts

- [ ] **Revoke credential** — delete the token, deploy key, or CI/CD variable
- [ ] **Update inventory** — mark the service account as decommissioned in the inventory
- [ ] **Verify dependent pipelines** — confirm no pipeline depends on the revoked credential (or update them)
- [ ] **Document in access request issue** — same audit trail as human users

---

## Access Review Schedule

| Review Type | Frequency | Owner | Artifact |
|-------------|-----------|-------|----------|
| Project-level membership audit | Quarterly | Project Maintainer | Export of members page + review notes |
| Group-level membership audit | Quarterly | Group Owner | Members export (Admin > Groups > [group] > Members) |
| Owner role audit | Quarterly | Platform Admin | List of all Owner-role users across all groups |
| Expired/inactive account audit | Monthly | Platform Admin | Users with no activity in 90+ days |
| Service account credential review | Quarterly | Platform Admin | Service account inventory reconciliation |
| Third-party access review | Monthly | Platform Admin | Third-party access register |
| HIPAA-scoped project review | Monthly | Platform Admin + Engagement Lead | Access list for all ePHI-containing projects |
| Client access closure verification | At engagement end | Account Owner | Offboarding checklist issue, closed |
| Privileged account review (Maintainer+) | Monthly | Platform Admin | List of all Maintainer and Owner accounts with justification |

**Quarterly review due dates**: Last Friday of March, June, September, December.

### Access Review Procedure

1. Export the members list for your group/project.
2. For each member, verify:
   - They still require their current role
   - Their engagement, employment, or contract is still active
   - No role elevation occurred without a documented access request
   - Their MFA is still enrolled and active
   - Their access expiry date is still appropriate
3. Remove or downgrade any member that fails any check.
4. Create an issue titled `Access Review [Group/Project] [Quarter YYYY]` with the checklist completed.
5. Attach or link the exported member list as evidence.
6. For any changes made, document the before state and the after state in the issue.

---

## Emergency Access (Break Glass) Procedure

For incident response or urgent production issues requiring elevated access when normal approval channels are unavailable.

### Conditions for Emergency Access

All three conditions must be true:

1. **Production system is impacted or at imminent risk** — not convenience, not "faster this way"
2. **Normal approval chain is unavailable** — you have attempted to reach the Platform Admin and your direct manager and received no response within 30 minutes
3. **Delay would cause material harm** — data loss, security breach, service outage, or compliance violation

### Break Glass Procedure

| Step | Action | Timeframe |
|------|--------|-----------|
| 1 | Open an emergency issue in `platform/access-requests` titled `BREAK GLASS: [reason] — [date]` | Immediate |
| 2 | Tag the Platform Admin and your direct manager (or on-call lead) in the issue | Immediate |
| 3 | Document: minimum role required, specific scope (project/group), estimated time window (max 48 hours), and what you intend to do with the access | Before access is granted |
| 4 | Obtain approval from at least one of the two tagged approvers (comment in the issue) | Before access is granted |
| 5 | Grant access with a **hard expiry date** — maximum 48 hours from grant time | Immediate after approval |
| 6 | The granting admin documents the exact grant details in the issue immediately after | Within 15 minutes of grant |
| 7 | Perform only the actions necessary to resolve the incident — nothing else | During access window |
| 8 | Revoke access manually at or before expiry — do not rely on automatic expiry alone | At or before expiry |
| 9 | Document what was accessed and what actions were taken in the issue | Within 4 hours of revocation |
| 10 | Close the issue with a complete incident timeline | Within 24 hours |

### Break Glass Rules

- **Two-person approval is not optional.** Granting yourself elevated access without approval is a policy violation regardless of urgency.
- **48-hour maximum.** No break glass access persists beyond 48 hours. If the incident requires longer elevated access, a standard access request must be filed.
- **All break glass events are audited.** The Platform Admin reviews every break glass issue in the next monthly review.
- **Break glass does not override tenant isolation.** Emergency access to one client's project does not grant access to another client's project.
- **Forensic logging.** All actions taken during a break glass window are captured in GitLab audit events and retained per the [Access Logging and Evidence](#access-logging-and-evidence) retention schedule.

### Post-Incident Review

Every break glass event triggers a post-incident review within 5 business days:

- [ ] Was the emergency genuine?
- [ ] Was the minimum necessary access granted?
- [ ] Were all actions within scope of the stated purpose?
- [ ] Were any changes made that need to be reviewed or reverted?
- [ ] Should the access request process be improved to prevent future emergencies of this type?

---

## Session Management Policy

### Session Timeouts

| Role | Idle Timeout | Absolute Timeout | Concurrent Sessions |
|------|-------------|------------------|-------------------|
| Guest / Reporter | 12 hours | 24 hours | Unlimited |
| Developer | 8 hours | 16 hours | 5 maximum |
| Maintainer | 4 hours | 8 hours | 3 maximum |
| Owner | 2 hours | 4 hours | 2 maximum |
| Service Account (API) | N/A (token-based) | Token expiry | N/A |

### Session Rules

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

---

## Privileged Access Workstation Requirements

Users with Maintainer or Owner roles must administer member access from devices that meet these requirements:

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

### Verification

Privileged access workstation compliance is verified:
- At initial provisioning of Maintainer or Owner role
- Annually during the platform administrator review
- Upon report of a security incident involving the user's device

Non-compliant workstations result in access suspension until compliance is restored.

---

## Segregation of Duties Matrix

No single individual should control both the request and the approval of an access grant, or both the granting and the auditing of access.

### Function Separation

| Function | Who Can Perform | Who Cannot Also Perform |
|----------|----------------|------------------------|
| **Request access** | Any user | Cannot also approve their own request |
| **Approve access requests** | Project Maintainer, Group Owner, Platform Admin | Cannot approve their own access requests |
| **Grant access (execute)** | Project Maintainer, Group Owner, Platform Admin | Should not be the same person who approved (where staffing permits) |
| **Review/audit access** | Platform Admin, designated auditor | Should not be the sole person who grants access to the scope being audited |
| **Revoke access** | Project Maintainer, Group Owner, Platform Admin | No restriction (revocation is risk-reducing) |
| **Modify access policy** | Platform Admin | Cannot be the sole reviewer of the policy change |
| **Break glass approval** | Platform Admin, direct manager, on-call lead | Cannot approve their own break glass request |

### Conflict Rules

| Conflict | Resolution |
|----------|-----------|
| Only one Platform Admin available | Document the conflict; second review within 5 business days by a Maintainer |
| Reviewer is also the only person with grant access | Acceptable with documentation; flag for next audit cycle |
| User needs to request and approve in the same workflow | Not permitted; escalate to the next level of authority |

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
| Access review artifacts | 3 years | SOC 2 CC6.3, ISO 27001 A.5.18 |
| Break glass incident records | 3 years | SOC 2 CC6.1, NIST 800-53 AC-2(2) |

### Evidence Collection for Auditors

When an auditor requests access control evidence, provide:

1. **Access request issues** — export from `platform/access-requests` project, filtered by date range
2. **Member exports** — CSV export from Admin > Groups > [group] > Members for each in-scope group
3. **Quarterly review issues** — search issues titled `Access Review [*] [Quarter YYYY]`
4. **Audit event logs** — export from Admin > Monitoring > Audit Events, filtered by event type and date range
5. **Service account inventory** — current inventory from `platform/service-accounts`
6. **Break glass records** — issues titled `BREAK GLASS:*` from `platform/access-requests`
7. **Policy document** — this document, versioned and dated

All evidence is provided as read-only exports. Auditors do not receive write access to any system.

---

## Prohibited Actions

The following actions are **never permitted** regardless of role, unless a documented exception has been approved by the Platform Administrator:

| Prohibited Action | Applies To | Compliance Reference |
|-------------------|-----------|---------------------|
| Sharing credentials, tokens, or SSH keys with another person | All roles | HIPAA 164.312(d), SOC 2 CC6.1, NIST IA-5 |
| Using a personal access token for automated processes (use Group/Project tokens) | All roles | SOC 2 CC6.1, CIS v8 5.4 |
| Using shared or generic accounts (every user must have a unique identity) | All roles | HIPAA 164.312(a)(2)(i), PCI DSS 8.1, NIST IA-2 |
| Granting a client access above their approved tier | Maintainer, Owner | SOC 2 CC6.3, HIPAA 164.308(a)(4) |
| Granting any user a role higher than their own current role | Maintainer | SOC 2 CC6.3, NIST AC-6 |
| Adding members to a group or project without a linked access request issue | Maintainer, Owner | SOC 2 CC6.2, ISO A.5.18 |
| Disabling branch protection rules on production branches | Maintainer, Owner | SOC 2 CC6.1, NIST AC-3 |
| Changing a project's visibility level to Internal or Public | Owner | SOC 2 CC6.6, ISO A.8.3 |
| Sharing a project with a group outside the client's assigned group tree | Owner | SOC 2 CC6.7, HIPAA 164.312(a)(1) |
| Granting Owner role to any client user | Platform Admin | SOC 2 CC6.1, HIPAA 164.308(a)(3) |
| Retaining access after an engagement ends | All roles | SOC 2 CC6.3, HIPAA 164.308(a)(3)(ii)(C), NIST PS-4 |
| Storing tokens or credentials in code repositories | All roles | SOC 2 CC6.1, PCI DSS 8.3, NIST IA-5 |
| Disabling or circumventing MFA | All roles | HIPAA 164.312(d), PCI DSS 8.2, NIST IA-2(1) |
| Accessing projects outside your authorized scope | All roles | SOC 2 CC6.6, HIPAA 164.312(a)(1), NIST AC-3 |

---

## Incident Response for Access Violations

### Severity Classification

| Severity | Description | Examples | Response Time |
|----------|------------|---------|---------------|
| **Critical** | Active unauthorized access to sensitive data; credential compromise confirmed | Stolen PAT used to access client project; unauthorized access to ePHI-containing repository | Immediate (within 1 hour) |
| **High** | Policy violation with potential data exposure | Shared credentials discovered; access granted without approval; client access to wrong tenant | Within 4 hours |
| **Medium** | Policy violation without confirmed data exposure | Expired access not revoked on time; missing access request documentation; MFA not enforced | Within 1 business day |
| **Low** | Process deviation with minimal risk | Access review completed late; service account inventory out of date | Within 5 business days |

### Response Procedure

| Step | Action | Owner |
|------|--------|-------|
| 1 | **Contain** — Revoke the compromised or unauthorized access immediately. Block the user account if necessary. | First responder (any Maintainer or Owner) |
| 2 | **Report** — Open a SECURITY issue in `platform/access-requests` titled `INCIDENT: [brief description] — [date]`. Tag the Platform Admin. | First responder |
| 3 | **Assess** — Determine scope: what was accessed, by whom, for how long, and what data was potentially exposed. | Platform Admin |
| 4 | **Remediate** — Rotate affected credentials. Revoke and re-provision access as needed. Patch the process gap that allowed the violation. | Platform Admin + relevant Maintainers |
| 5 | **Notify** — For incidents involving ePHI: assess whether HIPAA breach notification is required (164.408). For incidents involving CDE: assess PCI DSS incident reporting obligations. For all incidents: notify affected internal stakeholders. | Platform Admin |
| 6 | **Document** — Complete incident record in the SECURITY issue: timeline, root cause, remediation actions, and preventive measures. | Platform Admin |
| 7 | **Review** — Conduct post-incident review within 5 business days. Update this policy if the incident reveals a gap. | Platform Admin |

### Consequences

Access policy violations are handled proportionally:

| Occurrence | Internal Staff | Client Users | Third Parties |
|-----------|---------------|-------------|---------------|
| First (Low/Medium) | Documented warning; mandatory policy review | Engagement lead notified; access re-scoped | Sponsor notified; access re-scoped |
| First (High/Critical) | Immediate access suspension pending investigation | Immediate access revocation; engagement lead and client executive notified | Immediate access revocation; legal review of agreement terms |
| Repeat | Access suspension; escalation to HR | Access revocation; contract review | Access revocation; vendor relationship review |

---

## Escalation — Access Requests

| Situation | Contact | SLA |
|-----------|---------|-----|
| New access request (standard) | Open issue in `platform/access-requests` | 1 business day |
| Access modification (role change or scope change) | Open issue in `platform/access-requests` | 1 business day |
| Emergency access | Break glass procedure above | 2 hours |
| Access dispute or policy question | Tag `@platform-admin` in issue | Same business day |
| Suspected unauthorized access | Open a SECURITY issue immediately, tag `@platform-admin` | Immediate |
| HIPAA-related access concern | Tag `@platform-admin` + engagement lead | Within 4 hours |
| Service account credential exposure | Open a SECURITY issue, rotate credential immediately | Immediate |

> All access requests must be submitted as issues — not chat, not email, not verbal. The issue is the audit artifact.

---

## Policy Review and Update Schedule

| Review Activity | Frequency | Owner | Trigger |
|----------------|-----------|-------|---------|
| Full policy review | Annually (minimum) | Platform Admin | Calendar; or compliance framework update; or major platform change |
| Targeted section review | Quarterly (with access reviews) | Platform Admin | Findings from quarterly access reviews |
| Emergency policy update | As needed | Platform Admin | Security incident; audit finding; regulatory change |
| Compliance mapping review | Annually | Platform Admin + Compliance Lead | New framework adoption; framework version update |

### Version History

| Version | Date | Author | Summary |
|---------|------|--------|---------|
| 1.0 | 2026-03-26 | Wakeem Williams | Initial policy |
| 2.0 | 2026-03-26 | Wakeem Williams | Added HIPAA, PCI DSS, NIST 800-53, CMMC, CIS v8 mappings; added service account policy, session management, PAW requirements, SoD matrix, access logging, incident response, third-party access, definitions |

### Change Control

Changes to this policy follow this process:

1. **Propose** — Open an issue in `platform/policy-changes` describing the proposed change and rationale
2. **Review** — Platform Admin reviews; for material changes, a second reviewer is required
3. **Approve** — Platform Admin approves (or the second reviewer, if the Platform Admin proposed the change)
4. **Implement** — Update this document; update the version number and history table
5. **Communicate** — Notify all Maintainers and Owners of the change via the platform announcement channel
6. **Deploy** — Update the GitLab Member Guidelines (Admin Area > Appearance)

---

## Compliance Framework Mapping

<details>
<summary><strong>HIPAA Security Rule (45 CFR Part 164)</strong></summary>

### HIPAA Security Rule

Applies to all engagements involving electronic protected health information (ePHI). A signed BAA is required before any access is granted to HIPAA-scoped projects.

| HIPAA Control | Requirement | How This Policy Satisfies It |
|---------------|-------------|------------------------------|
| **164.312(a)(1)** — Access Control | Implement technical policies to allow access only to persons or software that have been granted access rights | Role-based access matrix with five defined levels; External User flag for tenant isolation; project/group-level scoping; access request issue required before any grant |
| **164.312(a)(2)(i)** — Unique User Identification | Assign a unique name and/or number for identifying and tracking user identity | Every user has a unique GitLab account; shared/generic accounts are prohibited (see Prohibited Actions); service accounts are individually tracked in inventory |
| **164.312(a)(2)(ii)** — Emergency Access Procedure | Establish procedures for obtaining necessary ePHI during an emergency | Break glass procedure with two-person approval, 48-hour maximum, mandatory post-incident review, and forensic logging |
| **164.312(a)(2)(iii)** — Automatic Logoff | Implement electronic procedures that terminate sessions after predetermined inactivity | Session timeout policy: idle timeouts from 2 hours (Owner) to 12 hours (Guest); absolute timeouts enforced; re-authentication required for sensitive actions |
| **164.312(a)(2)(iv)** — Encryption and Decryption | Implement mechanism to encrypt and decrypt ePHI | GitLab enforces TLS for all connections; data at rest encrypted via platform infrastructure; PAW requirements mandate disk encryption |
| **164.312(b)** — Audit Controls | Implement mechanisms to record and examine activity in systems containing ePHI | GitLab audit events capture all access-related actions; HIPAA-scoped logs retained 6 years; evidence collection procedure documented for auditors |
| **164.312(c)(1)** — Integrity Controls | Implement policies to protect ePHI from improper alteration or destruction | Protected branch rules prevent unauthorized code changes; role-based write restrictions; merge request approvals required |
| **164.312(d)** — Person or Entity Authentication | Implement procedures to verify identity of person or entity seeking access | MFA required for all users; hardware security keys required for Owner role; SSO via Zitadel OIDC; re-authentication for sensitive actions |
| **164.308(a)(3)(i)** — Workforce Security | Implement policies to ensure workforce members have appropriate access | Onboarding checklist requires identity verification, engagement confirmation, role justification, and MFA enrollment before access is granted |
| **164.308(a)(3)(ii)(A)** — Authorization and/or Supervision | Implement procedures for authorizing access to ePHI | Access requests require documented approval; client access tiers define maximum permissions per engagement type; approvals documented in issues |
| **164.308(a)(3)(ii)(B)** — Workforce Clearance Procedure | Implement procedures to determine access appropriateness | Role selection guide maps job functions to minimum roles; quarterly access reviews validate ongoing appropriateness; HIPAA-scoped projects reviewed monthly |
| **164.308(a)(3)(ii)(C)** — Termination Procedures | Implement procedures for terminating access when employment or engagement ends | Offboarding checklist: 24-hour standard, 4-hour involuntary; account blocking; credential rotation; cross-tenant verification; evidence preserved |
| **164.308(a)(4)(i)** — Information Access Management | Implement policies for authorizing access to ePHI | This entire policy; principle of least privilege; minimum role, minimum scope, minimum duration |
| **164.308(a)(4)(ii)(B)** — Access Authorization | Implement policies for granting access to ePHI | Client access tiers; approval authority matrix; BAA required before access to ePHI-containing projects |
| **164.308(a)(4)(ii)(C)** — Access Establishment and Modification | Implement policies for establishing, documenting, reviewing, and modifying access | Onboarding checklist (establishment); access review schedule (review); access request issues (documentation); offboarding checklist (modification/termination) |
| **164.308(a)(5)(ii)(C)** — Log-in Monitoring | Procedures for monitoring log-in attempts and reporting discrepancies | GitLab audit events log all authentication events including failures; session management policy limits concurrent sessions; failed login alerts configured |
| **164.314(a)(1)** — Business Associate Requirements | BAA required before business associate access to PHI | BAA execution is a prerequisite in the client access onboarding checklist for HIPAA-scoped engagements; BAA status verified in quarterly reviews |

</details>

<details>
<summary><strong>SOC 2 Type II — Trust Services Criteria</strong></summary>

### SOC 2 Type II

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **CC6.1** — Logical and Physical Access Controls | The entity implements logical access security software, infrastructure, and architectures over protected information assets | Role-based access matrix with five levels; External User flag for multi-tenant isolation; MFA enforced at group level; SSO via Zitadel; protected branch rules; session management with timeouts; PAW requirements for privileged users |
| **CC6.2** — Prior to Issuing System Credentials | Prior to issuing system credentials and granting system access, the entity registers and authorizes new internal and external users | Onboarding checklist requires identity verification, engagement confirmation, role justification, scope confirmation, MFA enrollment, and linked access request issue — all before access is granted |
| **CC6.3** — Based on Authorization | The entity authorizes, modifies, or removes access to data, software, functions, and other protected information assets based on roles, responsibilities, or the system design and changes | Offboarding checklist with 24-hour/4-hour SLA; quarterly access reviews with documented artifacts; access modification requires new access request issue; role changes documented with justification |
| **CC6.6** — Restricting Access | The entity implements logical access security measures to protect against threats from sources outside its system boundaries | External User flag mandatory for all non-staff; client access tiers restrict maximum permissions; third-party access policy with sponsor requirements; tenant isolation via group hierarchy |
| **CC6.7** — Restricting Access to Information Assets | The entity restricts the transmission, movement, and removal of information to authorized internal and external users and processes | Project-level scoping; group isolation per client; prohibited action: sharing project with unauthorized groups; prohibited action: changing visibility to Internal or Public; service account minimum scope |
| **CC6.8** — Preventing and Detecting Unauthorized Software | The entity implements controls to prevent or detect and act upon the introduction of unauthorized or malicious software | Protected branch rules prevent direct pushes to production; merge request approvals required; CI/CD pipeline security; container image scanning via Harbor |
| **CC7.1** — Monitoring for Unauthorized Access | The entity monitors system components and the operation of those components for anomalies that are indicative of malicious acts, natural disasters, and errors | GitLab audit events capture all access-related actions; login monitoring (success and failure); session management with concurrent limits; monthly inactive account audit; access logging with defined retention |
| **CC7.2** — Monitoring System Components | The entity monitors system components and the operation of those components for anomalies that are indicative of malicious acts, natural disasters, and errors affecting the entity's ability to meet its objectives | Quarterly access reviews; monthly privileged account reviews; monthly third-party access reviews; service account inventory reconciliation; break glass event auditing; incident response procedure |

</details>

<details>
<summary><strong>ISO 27001:2022 Annex A</strong></summary>

### ISO 27001:2022

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **A.5.10** — Acceptable Use of Information and Other Associated Assets | Rules for acceptable use and handling of information and associated assets must be identified, documented, and implemented | This policy document; role definitions with explicit "Can Do" and "Cannot Do"; prohibited actions table; incident response for violations |
| **A.5.15** — Access Control | Rules to control physical and logical access to information and other associated assets must be established and implemented based on business and information security requirements | Role-based access matrix; principle of least privilege (minimum role, scope, duration); client access tiers; third-party access categories; segregation of duties matrix |
| **A.5.16** — Identity Management | The full lifecycle of identities must be managed | Unique user IDs required (no shared accounts); onboarding checklist (provisioning); quarterly access reviews (validation); offboarding checklist (deprovisioning); account blocking not deletion (audit trail preservation) |
| **A.5.17** — Authentication Information | Allocation and management of authentication information must be controlled by a management process | MFA mandatory for all users; hardware keys required/recommended by role; PAT policy (no PATs for automation); service account credential rotation schedule; token scope restrictions |
| **A.5.18** — Access Rights | Access rights to information and other associated assets must be provisioned, reviewed, modified, and removed in accordance with the organization's topic-specific policy | Onboarding (provisioning); quarterly access reviews (review); access request issues (modification); offboarding within 24/4 hours (removal); all changes documented in issues |
| **A.8.2** — Privileged Access Rights | The allocation and use of privileged access rights must be restricted and managed | Owner limited to 2 platform administrators; Maintainer grants for clients require platform admin sign-off; monthly privileged account review; break glass procedure for emergency elevation; PAW requirements |
| **A.8.3** — Information Access Restriction | Access to information and other associated assets must be restricted in accordance with the established topic-specific policy on access control | Project visibility controls; group isolation per client; External User flag enforcement; protected branch rules; prohibited actions list; service account minimum scope |
| **A.8.5** — Secure Authentication | Secure authentication technologies and procedures must be established and implemented based on information access restrictions and the topic-specific policy on access control | MFA at group level; Zitadel OIDC SSO; session timeouts by role; re-authentication for sensitive actions; hardware security keys for privileged roles; concurrent session limits |

</details>

<details>
<summary><strong>NIST Cybersecurity Framework 2.0</strong></summary>

### NIST CSF 2.0 — PR.AA (Protect: Identity Management, Authentication, and Access Control)

| Subcategory | Requirement | How This Policy Satisfies It |
|-------------|-------------|------------------------------|
| **PR.AA-01** — Identities and Credentials | Identities and credentials for authorized users, services, and hardware are managed by the organization | Unique user accounts; service account inventory with human owners; credential rotation schedule; onboarding/offboarding procedures; PAT and SSH key governance |
| **PR.AA-02** — Identity Proofing | Identities are proofed and bound to credentials based on the context of interactions | Identity verification in onboarding checklist (email domain matching, engagement confirmation); third-party identity verified against contracting organization; auditor credentials verified against professional certification |
| **PR.AA-03** — Authentication | Users, services, and hardware are authenticated | MFA enforced at group level via Zitadel OIDC SSO; hardware security keys required for Owner; session management with re-authentication for sensitive actions; failed login monitoring |
| **PR.AA-04** — Identity Assertions | Identity assertions are protected, conveyed, and verified | SSO via Zitadel OIDC provides identity assertions; session binding to IP range; token-based authentication for service accounts with defined scopes and expiry |
| **PR.AA-05** — Access Permissions | Access permissions, entitlements, and authorizations are defined in a policy, managed, enforced, and reviewed | This entire policy; role matrix; least privilege principle; quarterly access reviews; segregation of duties; client tiers; third-party categories; access request issue workflow |
| **PR.AA-06** — Physical Access | Physical access to assets is managed, monitored, and enforced commensurate with risk | PAW requirements for privileged roles (disk encryption, screen lock, endpoint protection); no shared/public computers for Maintainer+; Cloudflare WARP for remote access |

</details>

<details>
<summary><strong>NIST 800-53 Rev 5 (Federal/Government Clients)</strong></summary>

### NIST 800-53

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **AC-2** — Account Management | Manage system accounts including establishing, activating, modifying, disabling, and removing accounts | Onboarding checklist (establish); access request workflow (activate); role modification via issues (modify); offboarding within 24/4 hours (disable/remove); quarterly reviews; service account inventory |
| **AC-2(1)** — Automated Account Management | Employ automated mechanisms to support management of system accounts | GitLab group MFA enforcement; automatic session expiry; access token expiry dates; membership expiry dates |
| **AC-2(2)** — Automated Temporary/Emergency Accounts | Automatically disable temporary and emergency accounts after defined time period | Break glass access: 48-hour hard maximum with mandatory manual revocation; contractor and client access: expiry dates required |
| **AC-2(3)** — Disable Accounts | Disable accounts when not needed for 90 days | Monthly inactive account audit identifies users with no activity in 90+ days; documented removal or justification required |
| **AC-3** — Access Enforcement | Enforce approved authorizations for logical access to information and system resources | Role-based access controls; protected branch rules; project and group visibility settings; External User flags; service account scope restrictions |
| **AC-5** — Separation of Duties | Implement separation of duties through assigned access authorizations | Segregation of duties matrix; requestor cannot approve own request; conflict rules documented; access reviewer should not be sole grantor |
| **AC-6** — Least Privilege | Employ least privilege, allowing only authorized accesses necessary for users to accomplish assigned tasks | Minimum role, minimum scope, minimum duration; role selection guide; Owner limited to 2 administrators; service account minimum scope |
| **AC-6(1)** — Authorize Access to Security Functions | Explicitly authorize access to security-relevant information and functions | Owner role audit; break glass procedure; protected branch management restricted to Maintainer+; admin panel access restricted to Owner |
| **AC-6(5)** — Privileged Accounts | Restrict privileged accounts to specific personnel | Owner limited to maximum 2; Maintainer grants for clients require platform admin sign-off; monthly privileged account review |
| **AC-7** — Unsuccessful Logon Attempts | Enforce limit of consecutive invalid logon attempts; automatic lockout | GitLab account lockout after failed attempts; login monitoring via audit events; session management policy |
| **AU-2** — Audit Events | Identify events that the system must be capable of auditing | Access logging section defines all logged event categories: authentication, member management, token lifecycle, permission changes, administrative actions, SSH key management |
| **AU-6** — Audit Review, Analysis, and Reporting | Review and analyze audit records for indications of inappropriate or unusual activity | Quarterly access reviews analyze member lists; monthly privileged account reviews; monthly inactive account audits; break glass post-incident reviews; incident response procedure |
| **AU-11** — Audit Record Retention | Retain audit records for defined period | Retention schedule: 1-year minimum for most logs; 3-year for member management and admin events; 6-year for HIPAA-scoped; evidence collection procedure for auditors |
| **IA-2** — Identification and Authentication | Uniquely identify and authenticate organizational users | Unique GitLab accounts; no shared accounts (prohibited action); MFA required; Zitadel OIDC SSO |
| **IA-2(1)** — MFA to Privileged Accounts | Implement MFA for access to privileged accounts | MFA required for all roles; hardware security keys required for Owner; recommended for Maintainer |
| **IA-2(2)** — MFA to Non-Privileged Accounts | Implement MFA for access to non-privileged accounts | MFA enforced at group level for all roles including Guest and Reporter |
| **IA-5** — Authenticator Management | Manage system authenticators including initial distribution, lost/compromised, and revocation | PAT policy; SSH key management; service account credential rotation (annual minimum, 90-day for third-party API keys); offboarding credential revocation; token scope restrictions |
| **IA-5(1)** — Password-Based Authentication | For password-based authentication, enforce defined composition and complexity | Managed via Zitadel identity provider policy; platform enforces MFA as additional factor |
| **PS-4** — Personnel Termination | Upon termination, disable access within defined timeframe, retrieve credentials, conduct exit interview | Offboarding checklist: 24-hour standard, 4-hour involuntary; account blocking; credential rotation; cross-tenant verification; evidence preservation |
| **PS-5** — Personnel Transfer | Review and confirm ongoing operational need for current access when personnel are reassigned or transferred | Access modification requires new access request issue; quarterly reviews validate role appropriateness against current assignment; role downgrades documented |

</details>

<details>
<summary><strong>PCI DSS 4.0 (Payment System Engagements)</strong></summary>

### PCI DSS 4.0

Applies when the platform is used for engagements involving cardholder data environments (CDE).

| Requirement | Description | How This Policy Satisfies It |
|-------------|-------------|------------------------------|
| **7.1** — Processes and mechanisms for restricting access are defined and understood | All personnel understand the access control policy | This documented policy; role definitions; prohibited actions; version control and communication of changes |
| **7.2.1** — Access is appropriately defined and assigned | An access control model is defined and includes coverage of all system components | Role-based access matrix; five defined levels with explicit capabilities and restrictions; service account types with defined scopes |
| **7.2.2** — Access is assigned based on job classification and function | Access is assigned to users based on job classification and function | Role selection guide maps job functions to minimum roles; client access tiers map engagement types to maximum permissions |
| **7.2.3** — Required privileges are approved by authorized personnel | Privileges are approved by management | Access request issue workflow; approval authority defined per tier; break glass two-person approval |
| **7.2.4** — Access control systems are configured for least privileges | All user accounts and related access privileges are reviewed at least once every six months | Quarterly access reviews (exceeds requirement); monthly privileged account reviews; monthly inactive account audits |
| **7.2.5** — Access is managed with defined assignment and revocation | All application and system accounts and related access privileges are assigned and managed | Service account policy; human owner for every service account; decommissioning on project closure |
| **7.2.5.1** — Access by third parties is managed | Access by third-party vendors is managed according to defined requirements | Third-party access section; sponsor requirement; monthly review; legal agreement prerequisite |
| **7.3.1** — Access is appropriately managed via established process | An established process exists for requesting, approving, revoking, and managing access | Access request issue workflow; onboarding checklist; offboarding checklist; break glass procedure; escalation table |
| **7.3.2** — Access is appropriately managed through revocation | Access reviews confirm all accounts and privileges are valid | Quarterly access reviews with documented artifacts; removal of users failing any check |
| **7.3.3** — Access management through disabling unused accounts | Inactive accounts are removed or disabled within 90 days | Monthly inactive account audit; accounts with no activity in 90+ days flagged and actioned |
| **8.1.1** — All users are assigned unique IDs before access | User identification management ensures unique IDs | Unique GitLab accounts mandatory; shared/generic accounts prohibited; service accounts individually tracked |
| **8.1.2** — Shared, group, or generic IDs are not used | Shared, group, or generic accounts are not used | Prohibited action: shared accounts; service accounts have individual identities and human owners |
| **8.2.1** — MFA for all access into the CDE | MFA is implemented for all access to CDE components | MFA enforced at group level; hardware security keys for privileged roles |
| **8.2.2** — MFA is implemented for all remote network access | MFA for remote access to the network | MFA via Zitadel OIDC SSO; Cloudflare WARP for remote access; session binding to IP |
| **8.3.1** — All user access is authenticated using at least one factor | Strong cryptography for authentication | Zitadel OIDC SSO with MFA; token-based authentication for service accounts; SSH key authentication |
| **8.3.4** — Invalid authentication attempts are limited | Lockout after no more than 10 invalid attempts | GitLab account lockout after repeated failures; login attempt monitoring via audit events |
| **8.3.5** — Passwords/passphrases meet minimum complexity | If passwords/passphrases are used as authentication factor | Managed via Zitadel identity provider password policy |
| **8.3.6** — Passwords changed every 90 days if sole authentication factor | Password change requirements | MFA is required (passwords are never the sole factor); service account credentials rotated per schedule |
| **8.3.9** — Passwords/passphrases for application and system accounts changed periodically | Application and system account passwords changed at least once every 12 months | Service account credential rotation: annual minimum; 90-day for third-party API keys |
| **8.6.1** — System or application accounts managed based on least privilege | Manage system/application account access and permissions | Service account policy: minimum scope, human owner, rotation schedule, quarterly inventory reconciliation |
| **8.6.2** — Passwords/passphrases for interactive logins not hard-coded | No hard-coded credentials in scripts or source | Prohibited action: storing tokens/credentials in repositories; service account credentials stored as masked CI/CD variables or in secrets vault |

</details>

<details>
<summary><strong>CIS Controls v8</strong></summary>

### CIS Controls v8

| Control | Requirement | How This Policy Satisfies It |
|---------|-------------|------------------------------|
| **5.1** — Establish and Maintain an Inventory of Accounts | Maintain inventory of all accounts in the enterprise | GitLab admin user list; service account inventory in `platform/service-accounts`; quarterly reconciliation |
| **5.2** — Use Unique Passwords | Use unique passwords for each enterprise asset | Unique accounts (no shared credentials); PAT policy (no PAT reuse across integrations); one token per purpose for service accounts |
| **5.3** — Disable Dormant Accounts | Delete or disable dormant accounts after 45 days of inactivity | Monthly audit flags accounts with 90+ days of inactivity (acceptable control interval given quarterly reviews); flagged accounts are removed or justified |
| **5.4** — Restrict Administrator Privileges to Dedicated Administrator Accounts | Restrict administrator privileges to dedicated admin accounts | Owner role limited to 2 platform administrators; Owner used only for platform administration, not daily development work |
| **5.5** — Establish and Maintain an Inventory of Service Accounts | Maintain inventory of service accounts including owner and authorized use | Service account inventory in `platform/service-accounts` with purpose, owner, scope, credential type, and next rotation date; quarterly reconciliation |
| **5.6** — Centralize Account Management | Centralize account management through a directory or identity service | Zitadel OIDC SSO for all user authentication; GitLab admin panel for access management; centralized access request workflow via `platform/access-requests` |
| **6.1** — Establish an Access Granting Process | Establish and follow a process for granting access | Access request issue workflow; onboarding checklist; approval authority per tier; all grants documented |
| **6.2** — Establish an Access Revoking Process | Establish and follow a process for revoking access | Offboarding checklist with 24-hour/4-hour SLA; break glass revocation; engagement-end closure verification |
| **6.3** — Require MFA for Externally-Exposed Applications | Require MFA for all externally-exposed applications | MFA enforced at group level for all users; GitLab is externally accessible; Zitadel OIDC provides MFA |
| **6.4** — Require MFA for Remote Network Access | Require MFA for all remote network access | Zitadel OIDC SSO with MFA; Cloudflare WARP for remote access to platform infrastructure |
| **6.5** — Require MFA for Administrative Access | Require MFA for all administrative access | MFA required for all roles; hardware security keys required for Owner role; re-authentication for sensitive admin actions |
| **6.6** — Establish and Maintain an Inventory of Authentication and Authorization Systems | Maintain inventory of authentication systems | Zitadel (OIDC SSO), GitLab (RBAC), Cloudflare (Zero Trust) documented in platform architecture; service account inventory tracks all credential types |
| **6.7** — Centralize Access Control | Centralize access control through a directory service or SSO provider | Zitadel OIDC SSO for authentication; GitLab RBAC for authorization; centralized access request and review processes |
| **6.8** — Define and Maintain Role-Based Access Control | Define and maintain role-based access control | Five-role matrix with explicit capabilities; role selection guide; client access tiers; third-party categories; segregation of duties matrix |

</details>

<details>
<summary><strong>CMMC 2.0 (Department of Defense Clients)</strong></summary>

### CMMC 2.0

Applies to engagements supporting Department of Defense contracts requiring Controlled Unclassified Information (CUI) protection.

| Practice | Level | Requirement | How This Policy Satisfies It |
|----------|-------|-------------|------------------------------|
| **AC.L1-3.1.1** | L1 | Limit system access to authorized users, processes, and devices | Role-based access matrix; onboarding checklist; access request workflow; External User flag for tenant isolation |
| **AC.L1-3.1.2** | L1 | Limit system access to types of transactions and functions authorized users are permitted to execute | Role definitions with explicit "Can Do" and "Cannot Do"; protected branch rules; prohibited actions |
| **AC.L1-3.1.20** | L1 | Verify and control connections to external systems | External User flag; client access tiers; third-party access policy; group isolation |
| **AC.L2-3.1.3** | L2 | Control the flow of CUI in accordance with approved authorizations | Project-level scoping; group hierarchy for tenant isolation; prohibited action: sharing project with unauthorized groups; visibility restrictions |
| **AC.L2-3.1.4** | L2 | Separate the duties of individuals to reduce risk of malevolent activity | Segregation of duties matrix; requestor cannot approve own request; reviewer should not be sole grantor |
| **AC.L2-3.1.5** | L2 | Employ the principle of least privilege | Minimum role, minimum scope, minimum duration; role selection guide; Owner limited to 2 |
| **AC.L2-3.1.6** | L2 | Use non-privileged accounts for non-security functions | Owner role reserved for platform administration only; developers and maintainers use standard accounts for daily work |
| **AC.L2-3.1.7** | L2 | Prevent non-privileged users from executing privileged functions | Role matrix restricts capabilities by level; protected branch rules; admin panel restricted to Owner |
| **AC.L2-3.1.11** | L2 | Terminate sessions after defined period or conditions | Session timeouts by role; idle and absolute timeouts; concurrent session limits; re-authentication for sensitive actions |
| **AC.L2-3.1.12** | L2 | Monitor and control remote access sessions | Cloudflare WARP for remote access; session binding to IP; PAW requirements; audit logging of all sessions |
| **AC.L2-3.1.13** | L2 | Employ cryptographic mechanisms to protect remote access confidentiality | TLS enforced for all GitLab connections; Cloudflare tunnel encryption; SSH for git operations |
| **AC.L2-3.1.22** | L2 | Control information posted or processed on publicly accessible systems | Prohibited action: changing visibility to Internal or Public; default visibility is Private; Owner-only visibility changes |
| **IA.L1-3.5.1** | L1 | Identify system users, processes, and devices | Unique GitLab accounts; service account inventory; no shared or generic accounts |
| **IA.L1-3.5.2** | L1 | Authenticate identities before allowing access | MFA via Zitadel OIDC; session management with re-authentication |
| **IA.L2-3.5.3** | L2 | Use multifactor authentication for local and network access to privileged accounts | MFA required for all roles; hardware keys required for Owner; recommended for Maintainer |
| **IA.L2-3.5.4** | L2 | Employ replay-resistant authentication mechanisms for network access to privileged accounts | Zitadel OIDC with PKCE (replay-resistant); TOTP is time-based (replay-resistant); hardware security keys (FIDO2/WebAuthn) |
| **IA.L2-3.5.7** | L2 | Enforce minimum password complexity and change of characters for new passwords | Managed via Zitadel identity provider password policy |
| **IA.L2-3.5.8** | L2 | Prohibit password reuse for a specified number of generations | Managed via Zitadel identity provider password policy (password history enforcement) |
| **IA.L2-3.5.9** | L2 | Allow temporary password use for system logons with immediate change | Managed via Zitadel identity provider (force password change on first login) |
| **IA.L2-3.5.10** | L2 | Store and transmit only cryptographically-protected passwords | Zitadel stores credentials with bcrypt/scrypt; TLS for all transmission; no plaintext credential storage |
| **IA.L2-3.5.11** | L2 | Obscure feedback of authentication information | GitLab login interface does not reveal whether username or password is incorrect; generic "authentication failed" message |

</details>

<details>
<summary><strong>Cross-Framework Control Mapping Matrix</strong></summary>

### Cross-Framework Control Mapping

This matrix maps equivalent controls across all frameworks for auditors working with multiple standards.

| Policy Section | SOC 2 | ISO 27001 | NIST CSF 2.0 | NIST 800-53 | HIPAA | PCI DSS 4.0 | CIS v8 | CMMC 2.0 |
|---------------|-------|-----------|--------------|-------------|-------|-------------|--------|----------|
| Role Definitions | CC6.1 | A.5.15, A.8.3 | PR.AA-05 | AC-3, AC-6 | 164.312(a)(1) | 7.2.1 | 6.8 | AC.L1-3.1.2 |
| Least Privilege | CC6.1 | A.5.15 | PR.AA-05 | AC-6 | 164.308(a)(4) | 7.2.2, 7.2.4 | 6.8 | AC.L2-3.1.5 |
| Client Access Tiers | CC6.6 | A.8.3 | PR.AA-05 | AC-3 | 164.308(a)(4)(ii)(B) | 7.2.5.1 | 6.8 | AC.L1-3.1.1 |
| Third-Party Access | CC6.6 | A.5.18 | PR.AA-05 | AC-2, PS-5 | 164.314(a)(1) | 7.2.5.1 | 6.1 | AC.L1-3.1.20 |
| Service Accounts | CC6.1 | A.5.16, A.5.17 | PR.AA-01 | IA-5, AC-6 | 164.312(a)(2)(i) | 8.6.1, 8.6.2 | 5.5 | IA.L1-3.5.1 |
| Onboarding | CC6.2 | A.5.18 | PR.AA-02 | AC-2, IA-2 | 164.308(a)(3)(i) | 7.3.1, 8.1.1 | 6.1 | AC.L1-3.1.1 |
| Offboarding | CC6.3 | A.5.18 | PR.AA-05 | PS-4, AC-2 | 164.308(a)(3)(ii)(C) | 7.3.2, 7.3.3 | 6.2 | AC.L2-3.1.5 |
| Access Reviews | CC6.3, CC7.2 | A.5.18 | PR.AA-05 | AC-2, AU-6 | 164.308(a)(4)(ii)(C) | 7.2.4 | 5.1 | AC.L2-3.1.5 |
| Break Glass | CC6.1 | A.8.2 | PR.AA-05 | AC-2(2), AC-6(1) | 164.312(a)(2)(ii) | 7.3.1 | 5.4 | AC.L2-3.1.7 |
| Session Management | CC6.1 | A.8.5 | PR.AA-03 | AC-7, AC-2(1) | 164.312(a)(2)(iii) | 8.3.4 | — | AC.L2-3.1.11 |
| PAW Requirements | CC6.1 | A.8.2, A.8.5 | PR.AA-06 | AC-6(1) | 164.312(a)(2)(iv) | — | — | AC.L2-3.1.12 |
| Segregation of Duties | CC6.1 | A.5.15 | PR.AA-05 | AC-5 | 164.308(a)(3) | 7.2.3 | 6.8 | AC.L2-3.1.4 |
| Access Logging | CC7.1 | A.8.5 | PR.AA-05 | AU-2, AU-6, AU-11 | 164.312(b) | 10.7 | 6.6 | AC.L2-3.1.12 |
| Prohibited Actions | CC6.1 | A.5.10 | PR.AA-05 | AC-3, IA-5 | 164.312(d) | 8.1.2, 8.6.2 | 5.2 | AC.L1-3.1.2 |
| Incident Response | CC7.2 | A.5.18 | — | AU-6 | 164.308(a)(6) | 12.10 | 6.2 | AC.L2-3.1.7 |
| MFA | CC6.1 | A.8.5 | PR.AA-03 | IA-2(1), IA-2(2) | 164.312(d) | 8.2.1, 8.2.2 | 6.3, 6.4, 6.5 | IA.L2-3.5.3 |
| Unique IDs | CC6.2 | A.5.16 | PR.AA-01 | IA-2 | 164.312(a)(2)(i) | 8.1.1, 8.1.2 | 5.1 | IA.L1-3.5.1 |

</details>

---

*Policy HS-AC-001 v2.0 — Effective 2026-03-26 — Approved by: Wakeem Williams, Platform Administrator*
*Next scheduled review: 2026-06-27*
*Classification: Internal — Compliance Sensitive*
