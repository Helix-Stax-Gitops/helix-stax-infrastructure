# Recovery: Cloudflare Account Compromised

**Scenario**: The Cloudflare account is under attacker control — credentials phished, password-reset phishing, session hijack, API token exfiltrated with admin scope. The attacker can modify DNS (traffic redirect), disable WAF, delete Workers, pull every Secret from Secrets Store, or destroy Zero Trust config. This is the most dangerous single-account compromise — CF sits at the edge of everything.

**Severity**: P0 — Active hostile control of DNS, edge security, and the secrets vault.

**RTO target**: 30 minutes to lock out; 8 hours to validate clean state
**RPO target**: 0 (DNS cache TTLs); up to the exfiltration window for secret exposure

---

## Symptoms

- Unfamiliar DNS records (traffic redirected, MX changes, new subdomains)
- CF Dashboard → Audit Log shows unfamiliar API calls or sessions
- Workers deleted, paused, or replaced
- Zero Trust policies changed (new service tokens, access groups, gateway rules)
- Email notifications about login from unknown location you didn't initiate
- 2FA reset email not triggered by you

---

## Prerequisites

- CF account primary email access (admin@helixstax.com)
- 2FA recovery codes (offline, not in CF itself) `[NEEDS USER INPUT]: confirm codes exist and are offline`
- A second CF account or team member with Admin role (emergency override) — `[NEEDS USER INPUT]: confirm secondary admin exists`
- Clean device (not the compromised workstation)

---

## Diagnosis

1. Log in from clean device to https://dash.cloudflare.com.
2. Profile → **Audit Log** — filter by last 24 hours, look for:
   - API calls from unfamiliar IPs
   - New tokens created
   - DNS records modified
   - Access applications changed
3. Profile → **Sessions** — list active sessions
4. Account → **Members** — confirm no unfamiliar members added
5. Account → **API Tokens** — list all tokens

---

## Recovery procedure

**Order matters. Lock credentials before inspecting damage.**

### Phase 1 — Lock out (target: 10 minutes)

1. **Revoke ALL sessions** — Profile → Sessions → Revoke all except current.
2. **Change password** — 32-char random, not reused. Profile → My Profile → Preferences → Change Password.
3. **Reset 2FA**:
   - Remove existing authenticator
   - Enroll new TOTP on a clean device OR a hardware key (YubiKey strongly recommended)
   - Regenerate recovery codes, store offline
4. **Revoke ALL API tokens** — Profile → API Tokens → delete every token. Automation will break. Accept this.
5. **Remove unfamiliar account members** — Members → Remove any not recognized. Be aggressive; you can re-add legitimate members later.

### Phase 2 — Inspect damage (target: 1 hour)

6. **DNS audit** — for every zone (`helixstax.net`, `helixstax.com`, `vacancyservices.com`):
   - Compare current records against your IaC source of truth (`opentofu/`)
   - Flag any record you didn't create
   - Capture screenshots before deleting (for the incident report)
7. **MX / email security** — critical to check early. Attackers often redirect MX to intercept password-reset emails:
   - Verify MX points to Postal (or Google Workspace)
   - Verify SPF/DKIM/DMARC records unchanged
8. **Workers & Pages** — Account → Workers & Pages → list all. Any unfamiliar deploys? Any paused / deleted critical Workers (e.g., `secrets-vault`)?
9. **Secrets Store / KV** — list namespaces. If `secrets-vault` KV was read by the attacker, every secret in it must be rotated (see Phase 3).
10. **Zero Trust** — Dashboard → Zero Trust:
    - Access applications unchanged
    - Service tokens list matches expected
    - Gateway rules unchanged
    - Tunnels (including `helix-apps`) intact
11. **Ruleset / WAF** — verify rules not weakened (e.g., bot fight mode disabled, firewall rules deleted)

### Phase 3 — Recover and rotate (target: 4 hours)

12. **Restore DNS** — apply OpenTofu to re-sync zone records:
    ```bash
    cd opentofu/cloudflare/
    tofu plan   # expect drift
    tofu apply
    ```
13. **Rebuild API tokens** — create new scoped tokens per the token taxonomy (see [cf-admin-token-lost.md](cf-admin-token-lost.md)).
14. **Assume all secrets in CF Secrets Store were read**. Rotate:
    - Every credential stored in the vault (HCLOUD_TOKEN, GITLAB_ROOT_PAT, B2 keys, Zitadel admin, CNPG superuser, Valkey AUTH, Mongo root, Harbor admin, Devtron admin, OIDC client secrets, SMTP creds, n8n credentials, OAuth app secrets)
    - See [all-vault-credentials-lost.md](all-vault-credentials-lost.md) for the full list and priority order
15. **Re-deploy Workers** from git source (don't trust in-CF state).
16. **Rotate CF Access service tokens** — see [cf-access-token-compromise.md](cf-access-token-compromise.md).

---

## Verification

1. Only your session is active.
2. DNS records match `tofu plan` output (no drift).
3. Every Worker's deployed version matches git HEAD.
4. Every Secret in the vault is newer than the compromise detection timestamp.
5. MX records produce a working email round-trip test.
6. Dependent services work: git push, ArgoCD sync, Grafana login.

---

## Post-recovery

- **audience::compliance** — HALT-level incident. File detailed record with timeline, exfiltration estimate, rotation log.
- Notify Cloudflare support with audit log export and request investigation assistance.
- Consider enrolling in CF Enterprise with dedicated account manager and stricter session controls.
- Enforce hardware-key 2FA on all account members (no TOTP fallback).
- Enable email alerts for login from new location, token creation, member changes.
- Post-mortem within 72 hours. Entry vector analysis critical.

---

## Related runbooks

- [cf-admin-token-lost.md](cf-admin-token-lost.md) — Re-issuing tokens
- [cf-access-token-compromise.md](cf-access-token-compromise.md) — Service token rotation
- [all-vault-credentials-lost.md](all-vault-credentials-lost.md) — Mass rotation
- [cf-dns-misconfiguration.md](cf-dns-misconfiguration.md) — DNS repair
- [security-incident-activation.md](security-incident-activation.md) — Incident flow
