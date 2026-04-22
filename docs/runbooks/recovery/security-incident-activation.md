# Recovery: Security Incident Activation

**Scenario**: A security incident has been detected or suspected — credential leak, account compromise, unauthorized access, data exfiltration, or a customer report of suspicious activity. This runbook starts the incident response clock. It does NOT replace the specific account-compromise runbooks — it coordinates them.

**Severity**: P0 by default. Downgrade only with evidence.

**RTO target**: 30 minutes to declare and begin response; 72 hours to post-mortem
**RPO target**: Depends on incident specifics

---

## audience::compliance

This runbook is the entry point for SOC 2 CC7.3 (System operations — incident response) evidence. Every activation produces a timeline record and a post-mortem.

---

## When to activate

Activate on ANY of:
- Confirmed credential exposure (token in public commit, screenshot, leaked transcript)
- Unusual activity in a managed account (Hetzner, Cloudflare, Backblaze, GitLab, Zitadel, AWS)
- Alert from a security tool (CrowdSec, WAF, Falco if deployed)
- Customer report of suspected breach or weird behavior
- Detection during routine audit (log anomaly, unexpected config change)

**When in doubt: activate.** Standing down is easy. Missing the first hour of an incident is not.

---

## Prerequisites

- CF Admin Token (for CF audit log + lockouts)
- Hetzner Cloud Console access
- B2 Console access
- Zitadel admin
- GitLab admin
- Empty timeline doc: `docs/incidents/{YYYY-MM-DD}-{slug}.md` — create at activation
- Physically offline copy of this runbook (screenshot, PDF) in case the incident affects your ability to reach it

---

## Response procedure

### Phase 0 — Declare (target: 5 minutes)

1. Create the incident timeline file:
   ```bash
   INCIDENT=2026-04-21-<slug>
   mkdir -p docs/incidents/
   cat > docs/incidents/$INCIDENT.md <<'EOF'
   # Incident: {title}

   **Status**: ACTIVE
   **Severity**: P0 (re-assess at Phase 1)
   **Declared by**: Wakeem Williams
   **Declared at**: {UTC timestamp}

   ## Timeline

   - {UTC timestamp} — Declared incident. Symptoms: ...

   ## Scope (WIP)

   - [ ] Systems affected:
   - [ ] Credentials potentially exposed:
   - [ ] Data potentially accessed:

   ## Actions taken

   1. {this list grows throughout response}

   ## Post-mortem

   (pending)
   EOF
   git add docs/incidents/$INCIDENT.md
   git commit -m "incident: declare $INCIDENT"
   # Do NOT push yet — incident details may be sensitive; hold until cleared
   ```
2. Log the declaration time and initial symptoms. **Every entry in this file must be timestamped (UTC).**
3. If the incident involves credentials or accounts, proceed directly to containment (Phase 1) BEFORE deep investigation.

### Phase 1 — Contain (target: 30 minutes)

Priority is stopping active damage. Don't investigate scope yet — cut off the attacker.

Execute the relevant sub-runbook(s):
- Hetzner account suspected → [hetzner-account-compromise.md](hetzner-account-compromise.md)
- Cloudflare account suspected → [cloudflare-account-compromise.md](cloudflare-account-compromise.md)
- Backblaze account suspected → [backblaze-account-compromise.md](backblaze-account-compromise.md)
- CF Access service token exposed → [cf-access-token-compromise.md](cf-access-token-compromise.md)
- Credentials in public commit → rotate via [all-vault-credentials-lost.md](all-vault-credentials-lost.md) (treat the exposed ones as compromised)

Log every containment action in the timeline with timestamp.

### Phase 2 — Assess scope (target: 2 hours)

1. For each system that could have been accessed, check logs:
   ```bash
   # CF audit log
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/user/audit_logs?per_page=100" | jq
   # Hetzner API log — Dashboard export
   # Backblaze — Dashboard usage / app key events
   # Zitadel — Console → Audit Log
   # GitLab — API: /api/v4/audit_events
   ```
2. Determine data exposure:
   - Did the attacker reach data stores (DBs, MinIO)?
   - Did they exfiltrate?
   - Which customers' data is potentially affected?
3. Update the timeline with scope findings.
4. Re-assess severity — downgrade only if strong evidence rules out broader access.

### Phase 3 — Eradicate (target: 4 hours)

1. Remove attacker artifacts (accounts, tokens, implants on servers):
   - Audit SSH authorized_keys on every server
   - Audit ServiceAccounts and RoleBindings in k8s for unfamiliar entries
   - Review CronJobs / scheduled jobs for unfamiliar ones
2. Patch the entry vector (phishing → retrain; token leak → rotate + scrub history; server exploit → patch + rebuild).

### Phase 4 — Recover (target: 8 hours)

1. Restore services that were taken offline during containment.
2. Verify integrity of data stores (checksums, row counts).
3. Communicate recovery to affected users if external customers were impacted.

### Phase 5 — Document & Review (target: 72 hours)

1. Complete the timeline file — every action, every finding.
2. Write the post-mortem section:
   - Root cause
   - Detection path (what worked, what didn't)
   - Response effectiveness
   - Follow-up actions with owners and deadlines
3. Commit and store. If the incident was customer-facing, prepare a public summary (see [docs/policies/disclosure-policy.md](../../policies/disclosure-policy.md) — `[NEEDS USER INPUT]: confirm exists`).
4. Update the Risk Register (ClickUp → 05 Compliance Program → Risk) with new risks identified.

---

## Verification

1. Timeline file is complete — no gaps between phases.
2. All containment actions verified (sessions revoked, tokens rotated, accounts locked).
3. Scope assessment is evidence-based, not assumption-based.
4. Post-mortem is scheduled (even if not yet complete) within 72 hours.

---

## Post-recovery

- **audience::compliance** — The incident file IS the evidence for CC7.3, CC7.4, CC7.5. Preserve forever.
- Update UCM entries for controls that had gaps surfaced.
- If regulatory notification required (GDPR 72-hour rule, HIPAA breach notification), track separately with counsel.
- Review incident-response runbook itself for gaps — did this runbook cover what actually happened?
- Schedule a quarterly IR tabletop exercise.

---

## Related runbooks

- All `*-compromise.md` runbooks in this directory
- [soc2-evidence-production.md](soc2-evidence-production.md) — Evidence from this incident
- `docs/runbooks/incident-response.md` — Higher-level process (severity, timelines, comms)
