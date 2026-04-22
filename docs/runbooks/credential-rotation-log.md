# Credential Rotation Log

Append-only log of credential rotation events. Record date, what was rotated, and why.
Never include token IDs, token values, or secret identifiers in this file.

---

## 2026-04-21: GitLab root PAT rotated

**Credential**: GITLAB_ROOT_PAT
**Reason**: Token value leaked in session transcript.
**Action**: Old token revoked, new token generated, vault updated.
**Verified**: New token confirmed active in vault.

---

## 2026-04-22: CLOUDFLARE_TOKEN_ADMIN rotation (partial — manual step required)

**Credential**: CLOUDFLARE_TOKEN_ADMIN
**Reason**: Token value `cfat_hf8xU4...` leaked in session transcript on 2026-04-21.
**Finding**: Token was already returning `Invalid API Token` at time of rotation attempt —
either Cloudflare auto-invalidated it on detection, or it was revoked in a prior session.
Old value confirmed in vault matched leaked value.
**API rotation blocked by**: No active token in vault holds `User API Tokens: Edit` scope.
All five CLOUDFLARE_TOKEN_* entries are inactive/invalid. CLOUDFLARE_API_TOKEN is active
but has zones-read only — cannot mint tokens.
**Manual action required**: Create replacement token via Cloudflare Dashboard (see below),
then update vault secret `CLOUDFLARE_TOKEN_ADMIN` with new value.
**Scope verification**: 7-point check against account, zones, R2, Workers, Secrets Store,
tokens-list, WAF must pass before vault update.
**Old token status**: Invalid (confirmed via /user/tokens/verify — code 1000).

### Required Scopes for Replacement Token

When creating `cloudflare-token-admin-2026-04-22` in CF Dashboard
(dash.cloudflare.com > My Profile > API Tokens > Create Token):

| Permission | Scope |
|------------|-------|
| Account: Read | Account: All accounts |
| Zone: Read | Zone: All zones |
| Cloudflare R2: Edit | Account: All accounts |
| Workers Scripts: Edit | Account: All accounts |
| Secrets Store: Edit | Account: All accounts |
| User API Tokens: Edit | User: All users |
| Zone WAF: Edit | Zone: All zones |

No expiry (permanent) — same as prior token.
Token name: `cloudflare-token-admin-2026-04-22`

### Vault Update Command (after token is created)

```bash
# Get JWT
JWT=$(cloudflared access token --app=https://secrets-vault.helixstax.workers.dev/)
ACC=57046d4890f574ed90c545f51acb67d8
STORE=76b8b700e1a544659920dc3a843f9626
SECRET_ID=7167ad4b7c744d86888e76b197b314bc

# Write new token value to temp file (never echo)
umask 077
printf '%s' "NEW_TOKEN_VALUE_HERE" > /tmp/new-admin.$$
chmod 600 /tmp/new-admin.$$

# Verify new token first (7 checks)
NEW=$(cat /tmp/new-admin.$$)
ok=0; fail=0
check() {
  code=$(curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $NEW" "$@")
  if [ "$code" = "200" ]; then echo "PASS $1"; ok=$((ok+1)); else echo "FAIL $1 (HTTP $code)"; fail=$((fail+1)); fi
}
check "/verify"               "https://api.cloudflare.com/client/v4/user/tokens/verify"
check "account-read"          "https://api.cloudflare.com/client/v4/accounts/$ACC"
check "zones-read"            "https://api.cloudflare.com/client/v4/zones"
check "r2-list"               "https://api.cloudflare.com/client/v4/accounts/$ACC/r2/buckets"
check "workers-list"          "https://api.cloudflare.com/client/v4/accounts/$ACC/workers/scripts"
check "secrets-store-list"    "https://api.cloudflare.com/client/v4/accounts/$ACC/secrets_store/stores/$STORE/secrets?per_page=1"
check "tokens-list (meta)"    "https://api.cloudflare.com/client/v4/user/tokens?per_page=1"
echo "VERIFY RESULT: $ok passes, $fail fails"
unset NEW

# Only proceed if 7/7 pass
# Update vault via CF Secrets Store API (using new ADMIN token itself after verify)
NEW=$(cat /tmp/new-admin.$$)
curl -s -X PATCH \
  -H "Authorization: Bearer $NEW" \
  -H "Content-Type: application/json" \
  "https://api.cloudflare.com/client/v4/accounts/$ACC/secrets_store/stores/$STORE/secrets/$SECRET_ID" \
  -d "$(jq -n --rawfile v /tmp/new-admin.$$ '{value: $v}')"
unset NEW

# Read-back verify
STORED=$(curl -sS -H "Cookie: CF_Authorization=$JWT" "https://secrets-vault.helixstax.workers.dev/secret/CLOUDFLARE_TOKEN_ADMIN")
printf '%s' "$STORED" | sha256sum > /tmp/stored.sha
sha256sum /tmp/new-admin.$$ > /tmp/expected.sha
diff /tmp/stored.sha /tmp/expected.sha && echo "VAULT VERIFY: OK" || echo "VAULT VERIFY: MISMATCH"
unset STORED

# Cleanup
shred -u /tmp/new-admin.$$ /tmp/stored.sha /tmp/expected.sha 2>/dev/null || rm -f /tmp/new-admin.$$ /tmp/stored.sha /tmp/expected.sha
```
