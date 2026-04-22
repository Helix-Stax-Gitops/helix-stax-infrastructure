# Recovery: Cloudflare Admin Token Lost

**Scenario**: The CF Admin API Token (full-access, used for Zero Trust, Workers, DNS management, Secrets Store, WAF) is lost, revoked, or otherwise unusable. Other scoped tokens (EDGE, WAF, WORKERS, ANALYTICS) continue to work, but admin-only operations are blocked.

**Severity**: P1 — Platform operates, but no admin changes possible.

**RTO target**: 15 minutes (manual Dashboard action required)
**RPO target**: 0

---

## Symptoms

- `curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" https://api.cloudflare.com/client/v4/user/tokens/verify` returns 401
- Zero Trust provisioning scripts fail
- `wrangler secret` operations fail with 403
- WAF Ruleset edits fail

---

## Prerequisites

- CF Dashboard login credentials (email + password + 2FA) — **stored in password manager, NOT in vault**
- Access to the 2FA method (TOTP app or hardware key)
- Recovery email access (admin@helixstax.com)

---

## Diagnosis

1. Verify the token is actually dead (not just a scope issue):
   ```bash
   TOKEN=$(wrangler secret get CF_ADMIN_TOKEN --name secrets-vault)
   curl -s -H "Authorization: Bearer $TOKEN" \
     https://api.cloudflare.com/client/v4/user/tokens/verify | jq
   ```
   - `success: true` — token works; this is a scope issue, not a loss
   - 401 / invalid — continue below

2. Check if other tokens still work (for partial ops):
   ```bash
   for name in CF_EDGE_TOKEN CF_WAF_TOKEN CF_WORKERS_TOKEN; do
     TOKEN=$(wrangler secret get $name --name secrets-vault)
     echo -n "$name: "
     curl -s -o /dev/null -w "%{http_code}\n" -H "Authorization: Bearer $TOKEN" \
       https://api.cloudflare.com/client/v4/user/tokens/verify
   done
   ```

---

## Recovery procedure

CF API tokens **cannot be created programmatically** — this is a hard CF platform constraint.

1. Log in to CF Dashboard → **My Profile** → **API Tokens** (https://dash.cloudflare.com/profile/api-tokens).
2. Click **Create Token** → **Create Custom Token**.
3. Fill in:
   - **Token name**: `CF_ADMIN_TOKEN - $(date +%Y%m%d)`
   - **Permissions** (copy from token taxonomy):
     ```
     Account: Cloudflare Images — Edit
     Account: Cloudflare Tunnel — Edit
     Account: Zero Trust — Edit
     Account: Workers Scripts — Edit
     Account: Workers Secrets Store — Edit
     Account: Account Settings — Read
     Account: Access: Apps and Policies — Edit
     Account: Access: Service Tokens — Edit
     Zone: Zone — Edit
     Zone: Zone Settings — Edit
     Zone: DNS — Edit
     Zone: Zone WAF — Edit
     Zone: Page Rules — Edit
     Zone: Bot Management — Edit
     ```
   - **Zone Resources**: Include All zones from account `[NEEDS USER INPUT]: Helix Stax account`
   - **TTL**: 365 days (calendar-reminder 60 days before expiry)
   - **IP Address Filter**: optional — leave blank unless you have a static admin IP
4. Click **Continue to summary** → **Create Token**.
5. Copy the token (shown only once).
6. Store in vault:
   ```bash
   echo "NEW_TOKEN_VALUE" | wrangler secret put CF_ADMIN_TOKEN --name secrets-vault
   ```
7. Verify:
   ```bash
   curl -H "Authorization: Bearer NEW_TOKEN_VALUE" \
     https://api.cloudflare.com/client/v4/user/tokens/verify | jq
   # Expected: "status": "active"
   ```
8. Revoke the old token in CF Dashboard — **API Tokens** list → find the old one by prefix → Delete.

---

## Verification

1. Admin-scope probe:
   ```bash
   curl -H "Authorization: Bearer $NEW_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/storage/kv/namespaces" | jq .success
   # Expected: true
   ```
2. Zero Trust probe:
   ```bash
   curl -H "Authorization: Bearer $NEW_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/access/apps" | jq .success
   ```
3. `wrangler secret list --name secrets-vault` succeeds.

---

## Post-recovery

- **audience::compliance** — Log rotation in `credential-rotation-log.md` with cause (lost vs. compromised).
- If **compromised** (not just lost): rotate every secret the old token could have read from Secrets Store — assume the attacker pulled them all.
- Update `~/.claude/skills/cloudflare-infrastructure/` SKILL.md if taxonomy changed.
- Rotation calendar: set a reminder 305 days out (60 days before token expires).

---

## Related runbooks

- [cf-access-token-compromise.md](cf-access-token-compromise.md) — For CF Access Service Tokens (different system)
- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — If the whole account is compromised
- [all-vault-credentials-lost.md](all-vault-credentials-lost.md) — If vault itself was wiped
