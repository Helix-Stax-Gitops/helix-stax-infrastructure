---
policy: Platform Profile Image Policy
policy_id: POL-003
version: 1.0
effective_date: 2026-03-27
last_updated: 2026-03-27
next_review: 2027-03-27
author: Wakeem Williams
classification: Internal
status: Approved
---

# Platform Profile Image Policy — POL-003

## TLDR

Platform Profile Image Policy (POL-003) requires every user on the Helix Stax GitLab platform to maintain a professional, identifiable profile image. Required by ISO 27001 A.5.16, SOC 2 CC6.1, and NIST CSF PR.AA-01. Approved by Wakeem Williams.

---

## Policy Header

### Metadata

```
policy: Platform Profile Image Policy
policy_id: POL-003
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
- [x] All systems within scope: Helix Stax GitLab platform (gitlab.helixstax.net)
- [x] All data classifications: Public / Internal / Confidential / Sensitive

**Exempt from this policy:** Service accounts and bot users (automated pipeline accounts, GitLab Runner service users, integration tokens). These accounts must use a clearly labelled bot avatar — not a human photo.

---

## Policy Purpose & Authority

### Purpose Statement

Every user account on the Helix Stax platform must display a profile image that is professional and individually identifiable. This is not a cosmetic requirement.

During security incidents, access reviews, and client-facing work, the ability to visually confirm who is acting on a system matters. Default grey avatars, memes, and stock photos all produce the same failure: reviewers cannot identify an account at a glance. That gap creates risk in exactly the moments — incident response, code review, audit — where clarity is non-negotiable.

### Compliance Drivers

This policy is required by:

| Framework | Control ID | Requirement |
|-----------|-----------|-------------|
| ISO 27001 | A.5.16 | Identity management — users must be individually identifiable within systems |
| SOC 2 | CC6.1 | Logical and physical access controls — user identity must be verifiable |
| NIST CSF | PR.AA-01 | Identities and credentials are issued, managed, verified, revoked, and audited |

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

**Principle 1**: Every human user account must have a profile image that makes the person individually identifiable.

**Principle 2**: Profile images must meet minimum technical standards to be usable across the platform's UI at all display sizes.

**Principle 3**: Profile images must not introduce misrepresentation — no other company's branding, no shared group images, no AI-generated faces.

---

## Detailed Policy Requirements

### Requirement 1: Image Presence

**Requirement Statement**: Every user account must have a profile image uploaded. The platform default avatar (grey silhouette or auto-generated letter avatar) does not satisfy this requirement.

**Rationale**: Default avatars make accounts indistinguishable in activity feeds, merge request reviews, and audit logs. Reviewers and incident responders cannot confirm identity at a glance. This creates an access control gap at the exact point where identity confirmation matters most.

**Scope**: All human user accounts on the GitLab platform.

**Implementation Guidance**:
- [x] Upload a profile image to your GitLab account: Settings > Profile > Profile picture
- [x] Confirm the image is visible in your account preview before saving
- [x] New accounts must comply within 5 business days of account creation

**Compliance Evidence**: Quarterly audit of all active accounts via GitLab Admin Area > Users. Accounts with default avatars are flagged and logged.

**Responsible Party**: Each user is responsible for their own profile image. Platform Admin verifies compliance.

---

### Requirement 2: Image Quality Standards

**Requirement Statement**: Profile images must be a minimum of 200 x 200 pixels, must be in PNG or JPEG format, and must clearly show the individual's face or an approved company avatar.

**Rationale**: Images below 200 x 200 pixels render as unidentifiable blurs in GitLab's interface, particularly in merge request reviewer panels and audit views. PNG and JPEG are the only formats guaranteed to render correctly across all GitLab UI contexts.

**Scope**: All human user accounts.

**Implementation Guidance**:
- [x] Upload an image of at least 200 x 200 pixels (GitLab will accept larger and scale it down)
- [x] Use PNG or JPEG format only
- [x] Ensure the image is not blurry, heavily cropped, or obscured

**Compliance Evidence**: Visual review during quarterly audit. Images that fail the quality standard are flagged the same as missing images.

**Responsible Party**: Each user. Platform Admin flags violations.

---

### Requirement 3: Prohibited Content

**Requirement Statement**: Profile images must not display: AI-generated faces, memes or humour images, cartoon characters, another company's logo or branding, group photos, blurry or low-resolution images, or any image that does not represent the account holder.

**Rationale**: Prohibited images undermine the core purpose of this policy — individual identifiability. AI faces and stock photos look like real people but are not verifiable. Another company's logo creates confusion about affiliation, particularly in client-facing work. Group photos make it impossible to identify the account holder.

**Scope**: All human user accounts.

**Implementation Guidance**:
- [x] Use a professional headshot taken of yourself, or an approved company avatar (see Approved Alternatives below)
- [x] If you do not have a professional headshot, a clear, recent personal photograph that shows your face is acceptable
- [x] Do not use images from stock libraries, AI image generators, or other people's photos

**Approved Alternatives**: Users who prefer not to use a personal photo may use the official Helix Stax logo or an approved department avatar. Requests for approved alternatives must be submitted to the Platform Admin.

**Compliance Evidence**: Visual review during quarterly audit. Prohibited images are flagged and the account holder is notified.

**Responsible Party**: Each user. Platform Admin flags violations.

---

## Roles & Responsibilities

### Role Definitions

| Role | Responsibilities | Accountable For |
|------|------------------|-----------------|
| **Policy Owner** | Maintain this policy, respond to policy questions, approve exceptions | Policy accuracy, annual review |
| **Platform Admin** | Run quarterly compliance audits, notify non-compliant users, maintain exception log | Compliance audit cadence and remediation tracking |
| **Compliance Lead** | Verify audit completion, track remediation to closure | Compliance status, audit readiness |
| **All Users** | Upload a compliant profile image within 5 business days of account creation; update if image becomes non-compliant | Individual compliance |

---

## Exceptions & Waivers

### Exception Process

**Exceptions to this policy may be granted ONLY under these conditions:**

1. **Exception request submitted** to the Policy Owner with a written business justification
2. **Risk assessment completed** identifying the security impact of the exception
3. **Mitigation controls defined** — e.g., a descriptive display name if no image is possible
4. **Approval by** Policy Owner (Wakeem Williams)
5. **Documented in** exception register with an expiration date (maximum 12 months)
6. **Re-approval required** before expiration

**Exception register location**: `docs/policies/exception-register.md`

---

## Policy Violation & Enforcement

### Violation Reporting

**Policy violations must be reported to:**

- **Platform Admin / Policy Owner**: admin@helixstax.com (all violations)

### Consequences of Violation

| Violation Type | First Occurrence | Second Occurrence | Third Occurrence |
|---------------|-----------------|------------------|------------------|
| No profile image (new account, grace period expired) | Email reminder + 5-business-day deadline to comply | Written notice + account restricted to read-only | Account suspension pending resolution |
| Prohibited content (meme, AI face, another company's logo, etc.) | Immediate notification + 24-hour deadline to replace | Written warning + account restricted to read-only | Account suspension |
| Repeat non-compliance after prior written warning | Disciplinary action per HR policy | — | — |

---

## Implementation & Monitoring

### Control Implementation

| Control | Implementation Method | Responsibility | Timeline |
|---------|----------------------|-----------------|----------|
| Profile image presence check | Manual audit via GitLab Admin Area > Users | Platform Admin | Quarterly |
| Image quality review | Visual inspection during quarterly audit | Platform Admin | Quarterly |
| New account onboarding check | Manual check at 5-business-day mark after account creation | Platform Admin | Per new account |

### Monitoring & Compliance Verification

**How compliance is monitored:**

- [x] **Manual audit**: Every quarter (January, April, July, October). Platform Admin reviews all active accounts.
- [ ] **Automated detection**: Not currently implemented. A GitLab custom report or API export will be evaluated in Q4 2026.
- [x] **User certification**: Not required for this policy. Visual audit is sufficient.
- [x] **Third-party validation**: Covered under annual SOC 2 audit evidence collection.

### Key Control Indicators (KCIs)

| Indicator | Target | Frequency | Owner | Current Status |
|-----------|--------|-----------|-------|----------------|
| % active users with a compliant profile image | 100% | Quarterly | Platform Admin | Pending first audit |
| Profile image violations resolved within SLA | 100% within 5 business days | Per violation | Platform Admin | Pending first audit |
| New accounts compliant within 5 business days | 100% | Per new account | Platform Admin | Pending first audit |

---

## Policy Training & Awareness

### Training Requirements

**All users must:**

- [x] Be notified of this policy upon account creation (via welcome message or onboarding email)
- [x] Acknowledge understanding as part of platform onboarding
- [x] Be notified of any material changes to this policy

**Training provided by**: Platform Admin via onboarding email and platform announcement
**Completion tracking**: GitLab onboarding checklist issue per new user

---

## Policy Review & Updates

### Review Schedule

- [x] **Annual review** by 2027-03-27
- [x] **Triggered review** if a policy violation results in a compliance incident, or if GitLab platform updates change avatar behaviour
- [x] **Sunset date**: This policy is valid until 2027-03-27, at which point it must be re-approved or superseded

### Change Management

If this policy requires updates:

1. **Change request** submitted to Wakeem Williams
2. **Impact assessment** conducted — does the change affect compliance mapping?
3. **Stakeholder review** — Policy Owner review; legal review if scope changes significantly
4. **Approval** by Wakeem Williams
5. **Version increment** and effective date updated in metadata block
6. **Notification** sent to all platform users for any material changes

---

## Related Policies & Documents

**Related policies**:
- [gitlab-member-guidelines.md](gitlab-member-guidelines.md) — Governs role assignment and access control
- [gitlab-project-creation-policy.md](gitlab-project-creation-policy.md) — POL-004, governs project setup standards

**Supporting procedures/runbooks**:
- `docs/runbooks/ops/gitlab-quarterly-access-review.md` — Quarterly audit procedure (to be created)

**Standards/frameworks referenced**:
- [ISO 27001:2022 Annex A](https://www.iso.org/standard/82875.html)
- [NIST CSF 2.0 PR.AA](https://www.nist.gov/cyberframework)
- [SOC 2 Trust Services Criteria](https://www.aicpa.org/resources/article/soc-2-trust-services-criteria)

---

## Compliance Mapping

### Framework Mapping

| Framework | Controls Satisfied | Evidence |
|-----------|-------------------|----------|
| ISO 27001 | A.5.16 (Identity management) | Policy document + quarterly audit report |
| SOC 2 Type II | CC6.1 (Logical access controls) | Policy document + audit evidence |
| NIST CSF 2.0 | PR.AA-01 (Identity and credential management) | Policy alignment record |

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Stax Scribe (Documentation) |
| **Policy ID** | POL-003 |
| **Version** | 1.0 |
| **Effective Date** | 2026-03-27 |
| **Next Review** | 2027-03-27 |
| **Classification** | Internal |
