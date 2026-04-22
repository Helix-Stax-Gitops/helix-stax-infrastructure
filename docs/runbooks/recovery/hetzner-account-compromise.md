# Recovery: Hetzner Account Compromised

**Scenario**: The Hetzner Cloud account is under attacker control — credentials phished, API token leaked, 2FA bypassed. An attacker can destroy servers, exfiltrate snapshots, change firewall rules, or run up billing. Every server in the account (control plane, workers, OVH replacement, etc.) is at risk.

**Severity**: P0 — Active hostile access to production infrastructure.

**RTO target**: 30 minutes to lock out the attacker; 4 hours to validate clean state
**RPO target**: Depends on attacker action — worst case, total server destruction

---

## Symptoms

- Unfamiliar API calls in Hetzner audit log (dashboard → Security → API log)
- Unexpected servers created / destroyed
- 2FA reset email you didn't trigger
- Password change notification you didn't trigger
- Billing spike or new project created
- SSH key added to `helix-stax` project that you didn't add

---

## Prerequisites

- Hetzner primary account email access (admin@helixstax.com)
- 2FA recovery codes (stored offline, not in the vault) `[NEEDS USER INPUT]: confirm recovery code location`
- Payment method access (to reverse fraudulent charges if needed)
- A secondary device that is NOT the attacker's entry vector (don't log in from a compromised workstation)

---

## Diagnosis

1. Confirm compromise — evidence, not suspicion:
   - Log in from a clean device
   - Check Hetzner Dashboard → Security → Sessions → list active sessions
   - Check API Log → filter last 24h for unfamiliar IPs
2. Snapshot current state:
   - Screenshot the API log
   - Screenshot active sessions
   - Note every server currently listed (count, IPs, status)

---

## Recovery procedure

**Move fast. Lock out first, investigate after.**

1. **Terminate all other sessions** — Dashboard → Security → Sessions → Revoke all except your current clean session.
2. **Reset account password** — use a 32-char random password from an offline manager. New password must not be reused.
3. **Reset / rotate 2FA**:
   - If attacker changed 2FA: use recovery codes to regain access
   - Disable old 2FA, enroll new TOTP (different authenticator if the original was on a compromised phone)
   - Regenerate recovery codes, print them, store offline
4. **Revoke ALL API tokens**:
   - Dashboard → Security → API Tokens → delete every token
   - This will break automation until new tokens are issued — accept this
5. **Review firewall rules** in every project:
   - Dashboard → each project → Firewalls → confirm every rule matches what's in `opentofu/`
   - Delete any rule you don't recognize
6. **Review SSH keys** in project settings:
   - Delete any key you don't recognize
   - Re-add known admin keys from an offline source
7. **Audit all servers**:
   - Confirm count matches expected (heart, helix-worker-1, any in-flight Robot)
   - For each server: check for unusual snapshots, unfamiliar firewall rules, unexpected reverse DNS
   - If a server looks tampered with, treat it as compromised — see server-level forensics (out of scope for this runbook)
8. **Issue new API tokens** with minimal scopes:
   - One `HCLOUD_TOKEN_READONLY` for monitoring
   - One `HCLOUD_TOKEN_WRITE` for OpenTofu (scoped to infrastructure project only)
   - Store in CF Secrets Store immediately:
     ```bash
     echo "NEW_TOKEN" | wrangler secret put HCLOUD_TOKEN --name secrets-vault
     ```
9. **Update consumers** — OpenTofu, Ansible, backup CronJobs — verify each works with the new token.
10. **Check billing** — Dashboard → Billing → recent invoices. File a dispute with Hetzner for any fraudulent charges.

---

## Verification

1. Only your new session is active in Sessions tab.
2. Only your new 2FA device is listed.
3. Every API token was created within the last hour by you.
4. Every firewall rule matches `opentofu/` intent.
5. Server count and state match pre-incident expectations.
6. `tofu plan` in `opentofu/apps-cluster/` shows **no drift**:
   ```bash
   cd opentofu/apps-cluster/
   tofu plan
   # Expected: "No changes"
   ```

---

## Post-recovery

- **audience::compliance** — File a HALT-level incident record. Attach: audit log export, screenshots of attacker activity, timeline of containment actions.
- Notify Hetzner support (`support@hetzner.com`) with a summary of the incident and ask for a full audit log export going back 30 days.
- Rotate every secret the attacker could have pulled from compromised servers:
  - DB passwords (CNPG, Mongo)
  - Valkey AUTH
  - Any credentials stored on disk
  - SSH host keys on affected servers (may require server rebuilds)
- If any server is suspected of payload installation, treat it as unrecoverable — destroy and rebuild (see [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) or the applicable server runbook).
- Post-mortem within 72 hours. Identify entry vector. Add safeguards (hardware security key for Hetzner 2FA, IP allowlist for API tokens where supported).

---

## Related runbooks

- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — Likely follow-up audit
- [backblaze-account-compromise.md](backblaze-account-compromise.md) — Likely follow-up audit
- [security-incident-activation.md](security-incident-activation.md) — Broader incident flow
- [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) — If server rebuild required
