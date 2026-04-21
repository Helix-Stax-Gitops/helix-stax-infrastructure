---
title: "GitLab Instance Terms of Service (UI Copy)"
policy_id: POL-UI-001
category: ui-copy
classification: PUBLIC
version: "1.0"
effective_date: 2026-04-19
last_updated: 2026-04-19
next_review: 2027-04-19
author: "Wakeem Williams"
status: Approved
compliance_mapping:
  - framework: SOC 2
    controls: ["CC6.1", "CC6.3"]
  - framework: ISO 27001
    controls: ["A.5.10", "A.5.18"]
  - framework: NIST CSF
    controls: ["GV.PO-01", "PR.AA-03"]
related_documents:
  - "docs/policies/gitlab-terms-and-privacy.md (canonical long-form ToS)"
  - "docs/policies/acceptable-use-policy.md (POL-007)"
  - "docs/policies/privacy-policy.md (POL-012)"
---

# GitLab Instance Terms of Service (UI Copy)

## Purpose

This document contains the paste-ready copy for two GitLab admin settings fields on `platform.helixstax.net`:

1. **Admin -> Settings -> Sign-in restrictions -> Terms of Service and Privacy Policy**
2. **Admin -> Settings -> Sign-up restrictions -> Text shown to new users**

Both are short-form versions of the canonical policy at `docs/policies/gitlab-terms-and-privacy.md`. Keep them in sync when the canonical document changes.

---

# GitLab Terms of Service

*Paste the content below (between the horizontal rules) into the GitLab admin UI field.*

---

## Helix Stax GitLab Terms of Service

**Effective:** 2026-04-19
**Questions:** admin@helixstax.com

By using this GitLab instance, you accept these terms. Stop using the platform if you do not.

### 1. Who can use this platform

Access is provisioned by a Helix Stax administrator. There is no self-service sign-up. You were invited as an employee, contractor, or authorized collaborator of a Helix Stax engagement.

### 2. Your account

You are responsible for everything that happens under your account. Multi-factor authentication is required. Do not share credentials. Report suspected compromise to security@helixstax.com. Authentication runs through Zitadel at auth.helixstax.net; we do not store your password.

### 3. Acceptable use

Use this platform for Helix Stax engagements and authorized collaborative work. The Helix Stax Acceptable Use Policy (POL-007) applies in full. Do not:

- Store credentials, API keys, or secrets in repositories (use the CI/CD variable store)
- Upload regulated data (PHI, PCI, export-controlled) without written authorization
- Access projects you were not granted
- Run cryptocurrency mining, denial-of-service attacks, or anything illegal
- Share accounts or create shared accounts
- Upload malware or intentionally broken code
- Circumvent security, logging, or monitoring controls

### 4. Your code stays yours

Code and data you commit remain the property of you or your organization. Helix Stax claims no ownership over your work product. Open-source projects follow the license in their LICENSE file.

### 5. Privacy and monitoring

We collect the minimum needed to run the platform: username, email, profile data you provide, commit and activity metadata, and audit logs. Platform activity is logged and reviewed for security and compliance. Using the platform means you consent to that monitoring.

The full Privacy Policy (POL-012) covers retention, subprocessors, and your rights under GDPR, VCDPA, CCPA, and similar laws.

### 6. Suspension and termination

An administrator may suspend or delete your account if you violate these terms, if your account is compromised, or if we are required to by law. You can request account deletion by emailing admin@helixstax.com.

### 7. No warranty

This platform is provided as-is. We do not guarantee uptime, data permanence, or fitness for a particular purpose. Helix Stax is not certified against HIPAA, SOC 2, or similar frameworks today. Our controls are aligned with those frameworks, and we can sign a Business Associate Agreement for HIPAA-scoped work on request.

Our liability is capped at the greater of $5,000 USD or the fees you paid Helix Stax in the 12 months before a claim. We are not liable for indirect or consequential damages.

### 8. Governing law

These terms are governed by the laws of the Commonwealth of Virginia, United States. Disputes go to state or federal courts in Virginia.

### 9. Changes

We may update these terms. Material changes are announced by email and a platform banner at least 30 days before they take effect. Continued use after that date means you accept the updated terms.

### 10. The full version

The full Terms of Service and Privacy Policy live in our infrastructure repository at `docs/policies/gitlab-terms-and-privacy.md`. Where this short version and the canonical document differ, the canonical document controls.

---

# New User Welcome Text

*Paste the content below (between the horizontal rules) into the GitLab admin UI field.*

---

## Welcome to the Helix Stax platform

This GitLab instance is where Helix Stax runs consulting work, internal tooling, and approved collaborative projects.

A few things before you start:

- Your account was provisioned by a Helix Stax administrator. Access is by invitation only.
- Multi-factor authentication is required. Enroll a method within 24 hours.
- Unauthorized access attempts are prohibited. All activity is logged and reviewed.
- By continuing, you accept the Terms of Service on the sign-in page. The full policy lives in our infrastructure repository.

Questions about access, billing, or these terms: admin@helixstax.com
Security issues or suspected compromise: security@helixstax.com

---

## Open Items for Legal Review

Before enforcing these terms in a client-facing engagement, confirm the following with counsel:

1. The $5,000 liability cap may not survive scrutiny in an enterprise engagement. A counsel-reviewed Master Services Agreement should carry the real cap.
2. Virginia governing law is the stated choice per the Helix Stax LLC registration (VA Code Title 13.1 Chapter 12). The existing long-form `gitlab-terms-and-privacy.md` cites Georgia in Section 12.1, which conflicts with the LLC's state of formation. Pick one and make both documents match.
3. Consent to monitoring is legally sufficient in most US contexts. EU and UK users may require a separate consent flow for certain logging categories under GDPR.
4. The HIPAA language here says "aligned with" not "compliant" or "certified." That is accurate today but should be tightened when the OVH BAA is signed.
5. The 30-day notice for material term changes may not work if regulators require immediate changes. The canonical doc should have a carve-out for legally required amendments.

---

## Maintenance Notes

- Keep this file and `gitlab-terms-and-privacy.md` in sync. When the canonical long-form changes, update the short version here and repaste into the GitLab admin UI.
- Admin UI settings do not version-track. This file is the source of truth for what should be in the GitLab fields.
- Review annually or after any material change to the canonical policy.
