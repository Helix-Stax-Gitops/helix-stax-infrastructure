---
policy: Platform PWA Configuration and Usage Policy
policy_id: POL-005
version: 1.0
effective_date: 2026-03-27
last_updated: 2026-03-27
next_review: 2027-03-27
author: Wakeem Williams
classification: Internal
status: Approved
---

# POL-005 — Platform PWA Configuration and Usage Policy

## TLDR

POL-005 governs the configuration and use of the Progressive Web App (PWA) for the Helix Stax GitLab instance at platform.helixstax.net. It defines approved PWA manifest values, device eligibility criteria, installation procedures, offboarding revocation steps, and compliance mapping to NIST 800-53 AC-19 and HIPAA device management. Approved by Wakeem Williams.

---

## Policy Header

### Metadata

```
policy: Platform PWA Configuration and Usage Policy
policy_id: POL-005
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
- [x] All Helix Stax employees and contractors who access platform.helixstax.net
- [x] All devices used to install the GitLab PWA (managed and unmanaged)
- [x] The GitLab CE instance at platform.helixstax.net
- [x] Data classifications: Internal and Confidential

**Exempt from this policy:** Public-facing services on helixstax.com are not subject to this policy.

---

## Policy Purpose & Authority

### Purpose Statement

The Helix Stax GitLab instance at platform.helixstax.net is a Privileged Access System. It stores source code, infrastructure-as-code, secrets references, and compliance artifacts. Progressive Web App installation places a persistent shortcut and cached application shell on a device's OS — this creates a new attack surface that requires explicit governance.

This policy defines the approved PWA configuration values, the security controls that apply when the PWA is installed, and the procedures for granting and revoking PWA access. It exists to prevent unauthorized installation on unmanaged devices, ensure consistent branding across all deployed instances, and satisfy device access control requirements across NIST, SOC 2, ISO 27001, and HIPAA.

### Compliance Drivers

| Framework | Control ID | Requirement |
|-----------|-----------|-------------|
| NIST 800-53 | AC-19 | Access Control for Mobile Devices — restrict access, enforce configuration requirements |
| NIST 800-53 | AC-2 | Account Management — maintain authorized user list |
| NIST 800-53 | AC-17 | Remote Access — control and monitor access from personal and mobile devices |
| NIST CSF 2.0 | PR.AC-3 | Remote access is managed |
| NIST CSF 2.0 | ID.AM-1 | Physical devices and systems are inventoried |
| SOC 2 | CC6.1 | Logical and physical access controls |
| SOC 2 | CC6.6 | Logical access restricted to authorized users |
| ISO 27001 | A.6.2.2 | Teleworking — protect information accessed on personal devices |
| ISO 27001 | A.9.4.1 | Information access restriction |
| HIPAA | 45 CFR § 164.312(a)(1) | Access control — unique user identification, automatic logoff |
| HIPAA | 45 CFR § 164.312(d) | Person or entity authentication |
| HIPAA | 45 CFR § 164.310(d)(1) | Device and media controls |

### Policy Authority

| Role | Name | Approval Date |
|------|------|---------------|
| **Policy Owner** | Wakeem Williams | 2026-03-27 |
| **Approved By** | Wakeem Williams | 2026-03-27 |

---

## PWA Configuration Values

### Approved Manifest Configuration

The following values are the approved, locked configuration for the Helix Stax GitLab PWA manifest. Deviation requires a policy exception (see Exceptions section).

| Field | Value | Rationale |
|-------|-------|-----------|
| `name` | `Helix Stax Platform` | Full, unambiguous name. Identifies the system on device home screens and app switchers without abbreviation. |
| `short_name` | `HS Platform` | Fits within the 12-character OS label constraint. Distinguishes from other Helix Stax properties (e.g., a future client portal). |
| `description` | `Helix Stax internal development and deployment platform — authorized users only.` | States intended audience directly. The phrase "authorized users only" sets a deterrence signal for anyone who encounters the app on a shared or unauthorized device. |
| `start_url` | `/` | Loads the GitLab dashboard on launch. |
| `display` | `standalone` | Removes browser chrome (URL bar, navigation buttons). Users cannot navigate away from platform.helixstax.net within the PWA session. This is a security boundary — it prevents URL spoofing within the installed app. |
| `theme_color` | `#0D1117` | Helix Stax charcoal — brand-consistent, signals internal tooling. |
| `background_color` | `#0D1117` | Matches theme color for a consistent splash screen. |
| `scope` | `/` | Restricts PWA navigation to platform.helixstax.net. External link clicks open in the system browser, not within the PWA. |
| `orientation` | `any` | Supports both landscape (desktop/tablet) and portrait (mobile) without forcing a specific orientation. |

### Icon Requirements

| Size | Source File | Purpose |
|------|-------------|---------|
| 128×128 px | `business/brand/logo/helix-stax-mark-128.png` | PWA manifest icon (primary) |
| 192×192 px | Upscaled from 128px source at 1.5× | Android home screen, splash screen |
| 512×512 px | Upscaled from 128px source at 4× | Play Store badge, high-DPI splash |
| 180×180 px | Cropped from 192px for `apple-touch-icon` | iOS home screen |

**Requirements for all icon files:**
- Must use the approved mark from `business/brand/logo/helix-stax-mark-128.png`
- Must render on the charcoal background (`#0D1117`) — no transparent background without explicit charcoal fill
- Must not substitute third-party icons, GitLab's default fox icon, or any unapproved asset
- Must pass a 16×16 px legibility check before deployment — the mark must be recognizable at favicon size

**Why the approved icon matters:** A PWA icon appears on device home screens alongside personal apps. Using an unrecognized or off-brand icon increases the risk of users failing to recognize a malicious replacement. The approved mark is the control.

---

## Policy Principles & Requirements

### Principle 1: Approved Devices Only

The GitLab PWA must only be installed on devices that meet the Privileged Access Workstation (PAW) criteria defined in this policy. Installing on a personal, unmanaged, or shared device is prohibited.

### Principle 2: Session Integrity

PWA sessions inherit the same Zitadel OIDC authentication as browser sessions. Session tokens are never stored persistently by the PWA service worker. Users must re-authenticate after the Zitadel session expiry (default: 8 hours idle, 24 hours absolute).

### Principle 3: Approved Brand Assets

All PWA icons and visual configuration must use approved Helix Stax brand assets. No custom icons, no GitLab default branding, no third-party imagery.

### Principle 4: Revocation on Offboarding

PWA installation does not substitute for account access control. Revoking a user's Zitadel account immediately terminates their ability to use the PWA, regardless of whether the app is still installed on their device. The offboarding procedure in this policy must be executed within 24 hours of separation.

---

## Detailed Policy Requirements

### Requirement 1: PWA Manifest Values

**Requirement Statement:** The GitLab PWA manifest at platform.helixstax.net must use the approved configuration values defined in the "PWA Configuration Values" section of this policy. No field may be changed without a policy amendment.

**Rationale:** Consistent manifest values prevent confusion between authorized and unauthorized installations. The `display: standalone` setting and restricted `scope` are security controls, not cosmetic preferences.

**Scope:** The GitLab CE instance at platform.helixstax.net.

**Implementation Guidance:**
- [x] Configure the GitLab PWA manifest in the GitLab admin settings or via the manifest.json override
- [x] Verify `theme_color`, `background_color`, and icon paths after each GitLab CE upgrade
- [x] Confirm `display: standalone` and `scope: /` survive GitLab CE upgrades
- [x] Test manifest with Chrome DevTools > Application > Manifest after each change

**Compliance Evidence:** Screenshot of browser DevTools Application tab showing approved manifest values, taken monthly and stored in `docs/compliance/evidence/`.

**Responsible Party:** Wakeem Williams (Platform Engineering)

---

### Requirement 2: Approved Device Criteria

**Requirement Statement:** Users must only install the Helix Stax GitLab PWA on devices that meet all of the following criteria.

**Privileged Access Workstation (PAW) Criteria:**

| Criterion | Requirement |
|-----------|-------------|
| **Ownership** | Helix Stax-owned, or personal device explicitly approved by Wakeem Williams in writing |
| **OS** | Windows 10/11, macOS 13+, AlmaLinux 9+, iOS 16+, or Android 12+ |
| **Disk encryption** | Full-disk encryption enabled (BitLocker, FileVault, LUKS, or Android/iOS native) |
| **Screen lock** | Auto-lock after 5 minutes of inactivity, PIN or biometric required |
| **Antivirus/EDR** | Active, up-to-date endpoint protection (Windows Defender minimum on Windows; CrowdSec or equivalent on Linux) |
| **OS patching** | OS security patches applied within 14 days of release |
| **Shared device** | Device must not be shared with other household members or colleagues |

**Devices that must not have the PWA installed:**

- Public or shared computers (libraries, co-working spaces, hotel business centers)
- Any device that does not have full-disk encryption active
- Devices belonging to minors
- Devices with known compromise or active malware infection
- Devices that are not routinely patched

**Rationale:** The PWA caches an application shell on the device. On an unencrypted or shared device, that cached data and any cached session artifacts are accessible to other users.

**Scope:** All personnel who access platform.helixstax.net.

**Implementation Guidance:**
- [x] Self-certify device meets PAW criteria before installing the PWA
- [x] Record device in the device inventory (see Monitoring section)
- [x] Report any subsequent device compromise to Wakeem Williams within 4 hours

**Compliance Evidence:** Device inventory register with attestation dates; annual review by Wakeem Williams.

**Responsible Party:** Each user for their own device; Wakeem Williams for policy enforcement.

---

### Requirement 3: Security Behavior of the PWA

**Requirement Statement:** Users must understand that PWA installation does not change authentication requirements. The PWA session is governed by the same Zitadel OIDC controls as a standard browser session.

**Security considerations for users:**

| Behavior | PWA | Standard Browser |
|----------|-----|-----------------|
| Authentication | Zitadel OIDC — same as browser | Zitadel OIDC |
| Session expiry | 8-hour idle / 24-hour absolute (Zitadel default) | Same |
| Cached data | Application shell only — no source code, secrets, or file content | Varies by browser cache settings |
| Service worker scope | Restricted to platform.helixstax.net | Not applicable |
| Offline behavior | Login page displayed; no data served offline | Not applicable |
| External link handling | Opens in system browser, outside PWA scope | Opens in same browser session |
| Credential storage | Must NOT use browser "save password" within PWA | Must NOT use browser "save password" |

**Offline behavior and compliance implications:**

The GitLab PWA does not serve repository data, CI/CD configuration, or compliance artifacts offline. The service worker caches only the application shell (HTML, CSS, JavaScript assets). If a device is offline, the user sees the GitLab loading screen and cannot proceed. This design is intentional — it ensures no Internal or Confidential data is cached to local storage in a way that persists after session expiry.

**Rationale:** Users unfamiliar with PWA behavior may assume that installed apps work like native apps with local data storage. This section explicitly corrects that assumption to prevent misuse or false sense of offline availability.

**Scope:** All PWA users.

**Implementation Guidance:**
- [x] Read this section before installing the PWA
- [x] Do not configure the PWA browser to remember passwords for platform.helixstax.net
- [x] If the device is lost or stolen, report immediately — the Zitadel account revocation procedure terminates active sessions within 60 seconds

**Compliance Evidence:** User attestation on annual policy acknowledgment form.

**Responsible Party:** Each user.

---

### Requirement 4: PWA Installation Procedures

**Requirement Statement:** Users must install the GitLab PWA using only the approved procedures below. Installing via unofficial methods (e.g., third-party PWA wrappers, Electron shells) is prohibited.

#### 4.1 Google Chrome (Desktop — Windows, macOS, Linux)

1. Navigate to `https://platform.helixstax.net` in Chrome.
2. Authenticate with your Zitadel credentials.
3. Look for the install icon (computer screen with down arrow) in the browser address bar. If not visible, open the Chrome menu (three dots) and select **Install Helix Stax Platform**.
4. Click **Install** in the confirmation dialog.
5. The app opens in a standalone window. Verify the window title shows "Helix Stax Platform" and the address bar is absent.
6. The app is added to your OS applications folder and taskbar/dock.

**Verification:** Open the installed app. The title bar must show "Helix Stax Platform" and the Helix Stax mark icon must appear in the taskbar/dock.

#### 4.2 Microsoft Edge (Desktop — Windows)

1. Navigate to `https://platform.helixstax.net` in Edge.
2. Authenticate with your Zitadel credentials.
3. Open the Edge menu (three dots) and select **Apps > Install this site as an app**.
4. Confirm the name shown is "Helix Stax Platform." If a different name appears, stop and contact Wakeem Williams — the manifest may have changed.
5. Click **Install**.
6. Verify the standalone window opens with the Helix Stax icon.

**Verification:** Same as Chrome. The title bar must show "Helix Stax Platform."

#### 4.3 iOS (Safari — iPhone and iPad)

1. Open `https://platform.helixstax.net` in Safari. Chrome and Firefox on iOS do not support PWA installation.
2. Authenticate with your Zitadel credentials.
3. Tap the Share button (box with upward arrow) at the bottom of the screen.
4. Scroll down and tap **Add to Home Screen**.
5. The name field shows "HS Platform" — do not change it.
6. Tap **Add**.
7. The icon appears on your home screen using the Helix Stax mark on a charcoal background.

**Verification:** Tap the icon on your home screen. The app opens without the Safari chrome (no address bar, no tab bar). You are prompted to authenticate if your Zitadel session has expired.

**iOS-specific note:** iOS PWAs run in a separate browser process from Safari. Cookies and sessions do not share with Safari. You authenticate independently in the PWA.

#### 4.4 Android (Chrome — Android)

1. Open `https://platform.helixstax.net` in Chrome.
2. Authenticate with your Zitadel credentials.
3. Chrome displays a banner at the bottom: "Add Helix Stax Platform to Home screen." Tap **Add**.
4. If the banner does not appear, tap the Chrome menu (three dots) and select **Add to Home screen**.
5. Confirm the name is "HS Platform" and tap **Add**.
6. The icon appears on your home screen and in the app drawer.

**Verification:** Open the app from your home screen. The address bar is absent and the title bar shows the Helix Stax icon. Authenticate if the Zitadel session has expired.

---

### Requirement 5: PWA Revocation and Offboarding

**Requirement Statement:** When a user's access to platform.helixstax.net is revoked (resignation, termination, contract end, role change), the offboarding procedure below must be executed within 24 hours of separation.

**Access remains active at the OS level until Zitadel account deactivation.** Uninstalling the PWA from the device is not sufficient — the Zitadel account must be suspended or deleted first.

#### Offboarding Procedure

**Platform administrator (Wakeem Williams) must complete steps 1–3:**

1. Log in to the Zitadel admin console at `https://zitadel.helixstax.net`.
2. Navigate to the departing user's account under **Users**.
3. Click **Deactivate** (for temporary revocation) or **Delete** (for permanent separation). This action invalidates all active Zitadel sessions within 60 seconds, including active PWA sessions.
4. Remove the user from all GitLab groups and projects in platform.helixstax.net.
5. Document the revocation in the access review log at `docs/compliance/evidence/access-review.md` with: user name, date, action taken (deactivated/deleted), reason.

**Departing user must complete steps 6–8 (where applicable):**

6. On each device where the PWA is installed: open the device's app management settings and uninstall "HS Platform" / "Helix Stax Platform."
   - Windows: Settings > Apps > Installed Apps > Helix Stax Platform > Uninstall
   - macOS: Applications folder, drag to Trash
   - iOS: Long-press icon > Remove App > Delete App
   - Android: Long-press icon > Uninstall
7. Clear browser data for platform.helixstax.net in any browser previously used to access the platform.
8. Confirm uninstall is complete and notify Wakeem Williams.

**Verification:** After Zitadel account deactivation, attempt to log in at `https://platform.helixstax.net`. The Zitadel login screen must reject the credentials with an "Account deactivated" error.

**Responsible Party:** Wakeem Williams for steps 1–5; departing user for steps 6–8.

---

### Requirement 6: Icon and Branding Compliance

**Requirement Statement:** All icon files used in the PWA manifest must derive from the approved source file at `business/brand/logo/helix-stax-mark-128.png`. No substitutions are permitted without a policy amendment.

**Rationale:** Visual identity consistency is a security control as well as a brand requirement. An installer who encounters the approved icon on their home screen can immediately distinguish the legitimate app from a spoofed or malicious installation. This is most relevant on mobile, where the home screen icon is the primary trust signal.

**Implementation Guidance:**
- [x] Store generated icon files at `docs/assets/pwa/` within this repository
- [x] Regenerate icons after any approved brand mark update
- [x] Verify icon appearance on each supported platform after GitLab CE upgrades that may reset the manifest
- [x] Confirm the charcoal (`#0D1117`) background is applied — never deploy on a transparent background

**Compliance Evidence:** Screenshot of PWA icon as seen on a device home screen, taken after each GitLab CE upgrade.

**Responsible Party:** Wakeem Williams.

---

## Roles & Responsibilities

| Role | Responsibilities | Accountable For |
|------|------------------|-----------------|
| **Policy Owner (Wakeem Williams)** | Maintain this policy, approve exceptions, execute offboarding revocations, review device inventory | Policy accuracy, annual review, access revocation within 24 hours |
| **All PWA Users** | Install only on PAW-compliant devices, self-certify compliance, report device loss within 4 hours, complete annual attestation | Personal device compliance, immediate incident reporting |
| **Compliance Lead** | Verify compliance evidence is collected quarterly, track exception register | Audit readiness, control evidence completeness |

---

## Exceptions & Waivers

**Exceptions to this policy may be granted ONLY under these conditions:**

1. **Exception request submitted** to Wakeem Williams with written business justification
2. **Risk assessment completed** identifying the specific security impact of the exception
3. **Mitigation controls defined** to offset the risk (e.g., hardware security key required if device encryption waived)
4. **Approval by** Wakeem Williams
5. **Documented in** the exception register at `docs/policies/exception-register.md` with an expiration date not exceeding 90 days
6. **Re-approval required** before expiration

**Exception register location:** `docs/policies/exception-register.md`

**No exceptions are permitted for:**
- Using unapproved brand assets in the PWA manifest
- Installing the PWA on a device lacking full-disk encryption
- Delaying offboarding revocation beyond 48 hours under any circumstances

---

## Policy Violation & Enforcement

### Violation Reporting

**Policy violations must be reported to:**

- **Wakeem Williams**: admin@helixstax.com (all violations)

### Consequences of Violation

| Violation Type | First Occurrence | Second Occurrence |
|---------------|-----------------|------------------|
| Installed PWA on non-compliant device without reporting | Verbal warning + immediate device remediation or deinstall required | Written warning + access suspended pending review |
| Failed to report device loss within 4 hours | Written warning + mandatory security refresher | Access suspended |
| Unauthorized modification to PWA manifest values | Immediate access suspension + investigation | Termination |
| Delayed offboarding revocation (admin-side) | Written corrective action + process review | Escalation to board |

---

## Implementation & Monitoring

### Control Implementation

| Control | Implementation Method | Responsibility | Timeline |
|---------|----------------------|-----------------|----------|
| Zitadel session expiry (8-hour idle / 24-hour absolute) | Automated — Zitadel OIDC settings | Wakeem Williams | Active now |
| PWA manifest values locked | Manual — GitLab admin settings | Wakeem Williams | On next deployment |
| Device inventory register | Manual — `docs/compliance/evidence/` | Each user (self-report) + annual review | Quarterly |
| Offboarding revocation within 24 hours | Manual — Zitadel admin console | Wakeem Williams | On separation event |
| Icon asset control | Manual — version-controlled in repo | Wakeem Williams | On each GitLab upgrade |

### Monitoring & Compliance Verification

- [x] **Manual audit**: Device inventory reviewed quarterly
- [x] **Manual audit**: Exception register reviewed before each exception expiry date
- [x] **Manual audit**: Zitadel user list reviewed monthly against current personnel roster
- [x] **Manual audit**: PWA manifest values verified after each GitLab CE upgrade
- [x] **User certification**: Annual attestation that device remains PAW-compliant

### Key Control Indicators (KCIs)

| Indicator | Target | Frequency | Owner |
|-----------|--------|-----------|-------|
| % personnel with device in inventory register | 100% | Quarterly | Wakeem Williams |
| Time to revoke Zitadel account after separation | < 24 hours | Per event | Wakeem Williams |
| PWA manifest drift from approved values | 0 occurrences | After each GitLab upgrade | Wakeem Williams |
| Overdue exceptions in exception register | 0 | Monthly | Wakeem Williams |

---

## Policy Training & Awareness

**All personnel must:**

- [x] Read this policy in full before installing the GitLab PWA
- [x] Complete annual policy acknowledgment via signed attestation
- [x] Re-read this policy after any version increment

**Training provided by:** Wakeem Williams (direct briefing for new team members)
**Completion tracking:** Attestation records in `docs/compliance/evidence/policy-attestations/`

---

## Policy Review & Updates

### Review Schedule

- [x] **Annual review** by 2027-03-27
- [x] **Triggered review** on any GitLab CE major version upgrade, Zitadel configuration change, or security incident involving the platform
- [x] **Triggered review** if NIST 800-53, SOC 2, ISO 27001, or HIPAA requirements change in a way that affects device access controls

### Change Management

1. **Change request** submitted to Wakeem Williams with description of change and compliance impact
2. **Impact assessment** against NIST 800-53 AC-19, HIPAA 45 CFR § 164.312, and SOC 2 CC6.1
3. **Approval** by Wakeem Williams
4. **Version increment** — update `version` and `last_updated` in the policy header
5. **Personnel notification** — notify all current PWA users of the version change within 5 business days
6. **Attestation refresh** — require re-attestation if the change affects user responsibilities

---

## Compliance Mapping

### Framework Mapping

| Framework | Controls Satisfied | Evidence |
|-----------|-------------------|----------|
| NIST 800-53 | AC-2 (Account Management), AC-17 (Remote Access), AC-19 (Mobile Device Access Control) | Device inventory register, Zitadel user list, offboarding log |
| NIST CSF 2.0 | PR.AC-3 (Remote access managed), ID.AM-1 (Device inventory) | Device register, access review records |
| SOC 2 Type II | CC6.1 (Logical access controls), CC6.6 (Authorized user list) | Policy document, Zitadel audit logs, device register |
| ISO 27001 | A.6.2.2 (Teleworking), A.9.4.1 (Information access restriction), A.12.1.1 (Documented operating procedures) | Policy document, device attestation forms |
| HIPAA | 45 CFR § 164.312(a)(1) (Access control), 45 CFR § 164.312(d) (Authentication), 45 CFR § 164.310(d)(1) (Device and media controls) | Zitadel session configuration, offboarding records, device inventory |

### NIST 800-53 AC-19 Alignment Detail

AC-19 requires organizations to: establish usage restrictions and implementation guidance for mobile devices; authorize connection of mobile devices to organizational systems; monitor for unauthorized connections; and sanitize devices before connection if they have been outside organizational control.

This policy satisfies AC-19 by:
- Defining explicit device eligibility criteria (PAW requirements) before PWA installation is permitted
- Requiring self-certification and inventory registration for each device
- Restricting PWA data caching to application shell only — no organizational data persists offline
- Defining revocation procedures that terminate access independently of whether the PWA is uninstalled from the device
- Requiring immediate reporting of device loss or compromise (the 4-hour threshold)

### HIPAA Device Management Alignment

For any engagement where the Helix Stax platform handles Protected Health Information (PHI):

- The PWA does not cache PHI offline — the service worker scope is restricted to the application shell
- Zitadel session expiry (8-hour idle) satisfies the automatic logoff requirement under 45 CFR § 164.312(a)(2)(iii)
- Device loss reporting within 4 hours, combined with immediate Zitadel revocation, satisfies the device and media controls requirement under 45 CFR § 164.310(d)(1)
- Full-disk encryption on PAW devices satisfies the encryption and decryption addressable specification under 45 CFR § 164.312(a)(2)(iv)

---

## Related Policies & Documents

**Related policies:**
- Access Control Policy (forthcoming — POL-001)
- Acceptable Use Policy (forthcoming — POL-002)
- Incident Response Policy (forthcoming — POL-003)

**Supporting procedures:**
- `docs/gitlab/gitlab-member-guidelines.md` — GitLab project membership and access management
- `docs/runbooks/` — Operational runbooks for platform administration

**Standards referenced:**
- NIST Special Publication 800-53 Rev. 5, Control AC-19
- NIST Cybersecurity Framework 2.0
- HIPAA Security Rule, 45 CFR Part 164
- ISO/IEC 27001:2022 Annex A
- SOC 2 Trust Services Criteria (AICPA 2017, updated 2022)

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Policy ID** | POL-005 |
| **Version** | 1.0 |
| **Effective Date** | 2026-03-27 |
| **Next Review** | 2027-03-27 |
| **Classification** | Internal |
