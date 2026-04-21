# Member Access Policy -- Helix Stax Platform

| | |
|---|---|
| **Policy ID** | POL-001 |
| **Version** | 2.0 |
| **Effective** | 2026-03-27 |
| **Classification** | Internal |

This is **binding operational policy** for all access grants on the Helix Stax GitLab platform. For complete policy details, see **POL-001: Platform Access Control Policy**.

Questions or access requests: open an issue in `platform/access-requests`.

---

## Roles

| Role | What They Can Do | What They Cannot Do |
|------|-----------------|---------------------|
| **Guest** | View code, pipelines, issues; comment on MRs | Push code, run pipelines, modify settings |
| **Reporter** | Guest + create/close issues, view CI artifacts | Push code, create MRs, manage settings |
| **Developer** | Reporter + push to non-protected branches, create MRs, run pipelines | Manage members/settings, push to protected branches, delete projects |
| **Maintainer** | Developer + manage protected branches, CI/CD, members (up to Maintainer), runners | Delete projects/groups, change visibility, share with other groups |
| **Owner** | Full control (max 2 platform admins at any time) | Nothing -- unrestricted |

## Before Granting Access

Every access grant must satisfy: **minimum role** + **minimum scope** + **minimum duration**. All non-permanent members require an expiry date.

- All non-Helix Stax staff must be flagged as **External Users**
- All access requires a linked issue in `platform/access-requests`
- MFA is mandatory for every role

## Client Access Tiers

| Tier | Role | Approval |
|------|------|----------|
| Read-Only Stakeholder | Reporter + External | Account owner or project lead |
| Active Collaborator | Developer + External | Account owner + Maintainer |
| Client Technical Lead | Maintainer + External | Account owner + Platform Admin |
| Client Admin (Owner) | **Never granted** | N/A |

## Prohibited Actions

- Sharing credentials, tokens, or SSH keys
- Using PATs for automation (use Group/Project tokens)
- Shared or generic accounts
- Adding members without a linked access request issue
- Changing project visibility to Internal or Public
- Storing tokens or credentials in code
- Disabling MFA
- Granting non-US persons access to ITAR-scoped projects

## Offboarding

Complete within **24 hours** (4 hours for involuntary terminations): remove from all projects/groups, revoke tokens, rotate shared credentials, block account, document in issue.

## Violations

Report immediately by opening a SECURITY issue in `platform/access-requests`. Response times: Critical (1 hour), High (4 hours), Medium (1 business day), Low (5 business days).

---

*POL-001 v2.0 -- Approved by Wakeem Williams -- Next review: 2026-06-27*
