# Profile Image Policy (POL-003)

Every account must display a recognizable, professional profile image. This is a compliance requirement.

## Quick Check

- [ ] Image uploaded (not the default avatar)
- [ ] Professional headshot or company avatar
- [ ] At least 200 x 200 px, PNG or JPEG
- [ ] Clear, identifiable, not blurry

## Required

| Type | Acceptable |
|------|-----------|
| Professional headshot | Yes (preferred) |
| Company avatar (request from admin) | Yes |
| Clear personal photo showing your face | Yes |

## Not Allowed

| Image | Why |
|-------|-----|
| Default/blank avatar | Cannot verify identity |
| AI-generated face | Not verifiable |
| Meme, cartoon, pet, object | Not professional |
| Another company's logo | Affiliation confusion |
| Group photo | Cannot identify you |
| Blurry or low-res | Unusable |

## Service Accounts

| Account Type | Required Image |
|-------------|---------------|
| CI/CD runner | Helix Stax bot avatar with role label |
| Integration token | Helix Stax bot avatar with service name |

## Why This Matters

Profile images are an identity verification control. During code reviews, incident response, and client-facing work, reviewers confirm identity visually. A default avatar creates a security gap.

**Compliance**: ISO 27001 A.5.16, SOC 2 CC6.1, NIST CSF PR.AA-01

## Deadlines

- **New accounts**: 5 business days
- **Violations**: 24 hours to replace after notification
- **Non-compliance**: Read-only restriction, then suspension

## Exceptions

Contact admin@helixstax.com with justification. Max 12 months.

*Full policy: POL-003 — docs/gitlab/policies/gitlab-profile-image-policy.md*
