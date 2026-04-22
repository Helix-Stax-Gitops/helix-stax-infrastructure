# Recovery: Produce SOC 2 Audit Evidence

**Scenario**: A SOC 2 auditor has requested evidence for a specific control or control family (e.g., CC6.1 Access Controls, CC7.2 Monitoring, A1.2 Availability). You need to gather artifacts — logs, screenshots, policy documents, change records — within a timeframe the auditor specifies (typically 5-10 business days).

**Severity**: P2 — Not an outage, but missed deadlines risk audit findings (qualified opinion).

**RTO target**: Same-day acknowledgment; 5-10 business days to produce full evidence package
**RPO target**: N/A — evidence produced from existing records

---

## audience::compliance

This runbook is SOC 2-specific but the patterns apply to SOC 2 Type II, ISO 27001, HIPAA, PCI DSS 4.0, and CMMC 2.0 evidence requests.

---

## Symptoms

- Auditor email with evidence request list
- Missed control implementation (detected by auditor in walkthrough)
- Customer security questionnaire with deadline

---

## Prerequisites

- ClickUp access — 05 Compliance Program → Unified Control Matrix (UCM)
- Grafana / Loki access (for system logs as evidence)
- GitLab access (for config-as-code evidence)
- CF Audit Log access
- Zitadel audit log access
- AKSC naming convention for evidence files: `{CONTROL-ID}_{TYPE}_{DATE}_{VERSION}` (e.g., `CC6.1_screenshot_2026-04-21_v1.png`)

---

## Diagnosis

1. Parse the auditor's request — for each item, identify:
   - Which control(s) it maps to (cross-reference UCM)
   - What type of evidence is acceptable (screenshot, log excerpt, policy doc, config file)
   - The observation period (typically the 3-12 months preceding the audit)

2. Check UCM for existing evidence:
   ```
   ClickUp → 05 Compliance Program → UCM → filter by control → check "Evidence" custom field
   ```

3. If evidence doesn't exist yet, schedule the collection tasks with the deadline.

---

## Evidence production procedure

### Access Controls (CC6.x) — common requests

| Evidence type | Where to find it | How to export |
|---|---|---|
| User access listing | Zitadel Console → Users | Export CSV: Users page → Actions → Export |
| Privileged access review | Zitadel Console → Roles | Screenshot of admin role membership, signed off in ClickUp |
| MFA enrollment | Zitadel Console → Security → MFA | Screenshot of MFA required policy + user enrollment status |
| SSO config | Git: `helm/zitadel/values.yaml` + Zitadel IdP screenshots | Commit link + screenshot |
| Password policy | Zitadel Console → Login Policy | Screenshot of password requirements |
| Session timeout | Zitadel + CF Access | Policy excerpts from both |

### System Monitoring (CC7.x) — common requests

| Evidence type | Where to find it | How to export |
|---|---|---|
| Alerting config | Git: `helm/monitoring/alertmanager-config.yaml` | Commit link |
| Alert delivery proof | Rocket.Chat / email for last 90 days | Screenshots of 3-5 historical alerts |
| Log retention | Loki config + B2 archive | Config excerpt + B2 object count |
| Incident log | ClickUp: 03 Security Operations → Incidents | Export list as CSV, include all P1/P2 with remediation |
| Vulnerability scans | CrowdSec + any dependency scan results | Latest scan report export |

### Change Management (CC8.x) — common requests

| Evidence type | Where to find it | How to export |
|---|---|---|
| PR review policy | GitLab settings → Protected branches | Screenshot |
| Sample PRs showing review | GitLab recent MRs | Link to 5 representative MRs with review comments |
| Deployment approval | ArgoCD sync history | Screenshot of sync history with user attribution |
| Change log | CHANGELOG.md in repos | File reference |

### Availability (A1.x) — common requests

| Evidence type | Where to find it | How to export |
|---|---|---|
| Uptime data | Grafana dashboards (Synthetic Checks) | Export dashboard panel as PNG + data CSV |
| Backup verification | Logs of successful Velero / CNPG / Mongo restores | Loki query export |
| DR drill results | This recovery suite drill log (`disaster-recovery-checklist.md`) | Markdown doc + screenshots of successful drills |
| Incident response | ClickUp Incidents list | Same as CC7.x |

### Confidentiality (C1.x) — common requests

| Evidence type | Where to find it | How to export |
|---|---|---|
| Encryption at rest | Hetzner disk encryption confirmation + CNPG TLS + MinIO SSE | Screenshots / config excerpts |
| Encryption in transit | Traefik TLS cert details + CF TLS version policy | Screenshots |
| Key management | Sealed Secrets fingerprint runbook + CF Secrets Store access policy | Runbook link + Dashboard screenshots |

### Processing Integrity (PI1.x) — common requests

| Evidence type | Where to find it | How to export |
|---|---|---|
| Input validation | Code review from sample PRs | Link to PRs with validation examples |
| Error handling | Grafana error rate panel | Panel screenshot + SLO doc |
| Data accuracy | CNPG audit logs + application tests | Loki export |

---

## Collection procedure

1. For each evidence item:
   - Export the artifact per the table above
   - Name using convention: `{CONTROL-ID}_{TYPE}_{DATE}_{VERSION}.ext`
   - Store in `docs/evidence/{YYYY-Qn}/` (or an encrypted shared folder if sensitive)
   - Cross-link in UCM entry: ClickUp task → "Evidence" field → link
2. For screenshots:
   - Capture full browser URL (proves source)
   - Capture logged-in user (proves authority)
   - Capture timestamp (proves currency)
3. For log exports:
   - Include query used (auditor may request repro)
   - Include the time range
   - Scrub PII before sharing externally
4. For code / config:
   - Link to a specific commit SHA (not just branch)
   - Prefer GitLab permalinks
5. Package:
   - Index file (`evidence-manifest.md`) listing every artifact, which control(s) it addresses, and its filename
   - ZIP the evidence folder + manifest
   - Share via a time-limited link (avoid sending raw config) if transport is outside your auditor portal

---

## Verification

1. Every requested item has a corresponding file in the evidence package.
2. Every file is named per convention.
3. Manifest is complete and cross-references the auditor's request.
4. PII is scrubbed where applicable.
5. Links work from a machine not on your VPN (auditor must be able to open them).

---

## Post-recovery

- **audience::compliance** — Update UCM with new evidence links for every control covered.
- File the evidence package itself (encrypted) as evidence of evidence production (meta, but auditors care).
- After audit closes, review which evidence requests were hardest to produce. Automate the hardest ones:
  - Scheduled Grafana snapshots for availability metrics
  - Scheduled Zitadel user exports to B2
  - Scheduled CrowdSec vulnerability reports
- Onboard every new control into the UCM with a documented evidence-collection path — don't leave evidence discovery to audit time.

---

## Related runbooks

- [security-incident-activation.md](security-incident-activation.md) — For incident-based evidence (CC7.5)
- [credential-rotation-log.md](../credential-rotation-log.md) — For rotation evidence (CC6.6)
