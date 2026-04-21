# Cloudflare API Token Inventory & Runbook

**Maintainer**: Wakeem Williams (admin@helixstax.com)
**Last audited**: 2026-04-19
**Branch**: feat/origin-gitlab-deployment
**Status**: Active

---

## 1. Token Taxonomy

The design goal is 5–8 tokens that cover 95% of real operations without scope-hunting at 2 AM.
Each token maps to a functional domain; the cheat sheet in §5 tells you which to reach for.

| Token Name | Vault Key | Functional Domain | Scope Summary |
|---|---|---|---|
| `CLOUDFLARE_TOKEN_EDGE` | NEW — needs creation | Traffic & edge config | DNS R/W, Zone Settings R/W, SSL/TLS, Cache, Page Rules, Rate Limits |
| `CLOUDFLARE_TOKEN_WAF` | NEW — needs creation | Security posture | WAF Rulesets R/W, Firewall Rules R/W, Bot Management, Page Shield, Security Settings |
| `CLOUDFLARE_TOKEN_ACCESS` | Covered by EDGE for now | Identity & Zero Trust | CF Access Apps/Policies, Service Tokens, Gateway, WARP |
| `CLOUDFLARE_TOKEN_WORKERS` | Exists as `CLOUDFLARE_API_TOKEN_DEPLOY` | Compute & storage | Workers Scripts R/W, Routes, KV, R2, Queues |
| `CLOUDFLARE_TOKEN_ANALYTICS` | Exists as `CLOUDFLARE_API_TOKEN_READONLY` | Read-only observability | Zone Analytics, DNS Read, Tunnel Read, Access Read |
| `CLOUDFLARE_TOKEN_ADMIN` | NOT STORED IN VAULT — break-glass only | Account-level admin | All permissions (Global API Key equivalent) |

> **Note on CF Access**: The existing `CLOUDFLARE_API_TOKEN` covers Access apps already. A dedicated
> `CLOUDFLARE_TOKEN_ACCESS` token is deferred until Access policy management becomes a separate
> automation concern (e.g. n8n workflows provisioning service tokens). For now, EDGE covers it.

**Tokens in scope for this audit**: 5 existing + 2 needed (EDGE, WAF)

---

## 2. Audit: Existing 5 Tokens

Probed 2026-04-19 against 12 API endpoints. HTTP 200 = permitted, 403 = scope denied, 401 = invalid/expired.

### 2.1 Probe Results Matrix

| Endpoint | `CLOUDFLARE_API_TOKEN` | `CLOUDFLARE_API_TOKEN_INFRA` | `CLOUDFLARE_API_TOKEN_DEPLOY` | `CLOUDFLARE_API_TOKEN_READONLY` | `CLOUDFLARE_FULL_API` |
|---|---|---|---|---|---|
| Token verify | 200 (active) | 200 (active) | 200 (active) | 200 (active) | 401 (invalid) |
| DNS read | 200 | 200 | 403 | 200 | 401 |
| Zone settings read | 403 | 403 | 403 | 403 | 403 |
| WAF rulesets | 403 | 403 | 403 | 403 | 401 |
| Page Rules read | 200 | 200 | 403 | 403 | 403 |
| Firewall rules | 403 | 403 | 403 | 403 | 401 |
| Workers scripts | 403 | 403 | 200 | 403 | 429 |
| Access apps | 200 | 200 | 403 | 200 | 429 |
| Analytics | 403 | 403 | 403 | 404 | 429 |
| Tunnel list | 200 | 200 | 403 | 200 | 429 |
| Bot Management | 403 | 403 | 403 | 403 | 429 |
| Security level | 403 | 403 | 403 | 403 | 429 |
| Zone settings write | 403 | 403 | 403 | n/a | n/a |
| KV namespaces | 401 | n/a | n/a | 401 | n/a |
| R2 buckets | 403 | n/a | n/a | n/a | n/a |

> `429` on CLOUDFLARE_FULL_API = CF is rate-limiting/rejecting the malformed auth — not a scope result.

### 2.2 Per-Token Analysis

#### `CLOUDFLARE_API_TOKEN`
- **Current label**: "Scoped infra token - DNS/Zone/SSL/Tunnel/Access - rotated 2026-03-23"
- **Actual scope confirmed**: DNS R/W, Page Rules R/W, CF Tunnel R/W, CF Access R/W
- **Missing**: Zone Settings (SSL mode, security level, HSTS), WAF/Rulesets, Bot Management, Firewall Rules, KV, R2
- **Finding**: Token is effectively identical to `CLOUDFLARE_API_TOKEN_INFRA` (same token value stored twice under different names)
- **Recommendation**: **Keep** as `CLOUDFLARE_TOKEN_EDGE` candidate. Rotate and expand scope to cover Zone Settings during next rotation cycle. The duplicate `INFRA` entry is waste.

#### `CLOUDFLARE_API_TOKEN_INFRA`
- **Current label**: (no description)
- **Actual scope confirmed**: DNS R/W, Page Rules R/W, CF Tunnel R/W, CF Access R/W
- **Finding**: Identical token value to `CLOUDFLARE_API_TOKEN`. This is a naming duplicate, not a distinct token.
- **Recommendation**: **Revoke** after `CLOUDFLARE_TOKEN_EDGE` is created and confirmed working. Remove `INFRA` binding from wrangler.jsonc and vault. Cleanup removes confusion.

#### `CLOUDFLARE_API_TOKEN_DEPLOY`
- **Current label**: (no description)
- **Actual scope confirmed**: Workers Scripts R/W only
- **Finding**: Narrow Workers-only token. Does not cover KV namespaces or R2 (those returned 403 on the account-level endpoint).
- **Recommendation**: **Keep and rename** to `CLOUDFLARE_TOKEN_WORKERS`. Expand scope to include KV and R2 when those are actively used. Already fits the taxonomy perfectly.

#### `CLOUDFLARE_API_TOKEN_READONLY`
- **Current label**: (no description)
- **Actual scope confirmed**: DNS Read, CF Tunnel Read, CF Access Read
- **Notable gap**: Zone Settings Read returned 403. Analytics returned 404 (endpoint exists but no data permission). KV returns 401 (Workers permission, not zone).
- **Finding**: Functions as a read-only token for DNS, Tunnels, and Access. Fits the `CLOUDFLARE_TOKEN_ANALYTICS` taxonomy slot.
- **Recommendation**: **Keep and rename** to `CLOUDFLARE_TOKEN_ANALYTICS`. Add Zone Analytics Read scope on next rotation to close the 403 on analytics/dashboard.

#### `CLOUDFLARE_FULL_API`
- **Current label**: (no description)
- **Finding**: Value starts with `cfk_` — this is a **Cloudflare Origin CA Key**, not an API token and not a Global API Key. It cannot authenticate to the CF API v4. The 401 responses are expected and correct. All 429s were CF rate-limiting the malformed Authorization header.
- **Recommendation**: **Mark for removal from vault**. This credential belongs in the TLS/certificate workflow, not the API token vault. If you need the Origin CA Key for automation, store it as `CLOUDFLARE_ORIGIN_CA_KEY` with a clear comment. The current binding as "FULL_API" is actively misleading.

---

## 3. Token Gap: What Is Missing

### 3.1 The WAF Gap (blocks current work)

None of the 5 tokens can read or write:
- WAF Rulesets (`/zones/{id}/rulesets`)
- Firewall Rules (`/zones/{id}/firewall/rules`)
- Bot Management settings (`/zones/{id}/bot_management`)
- Security level / Security settings (`/zones/{id}/settings/security_level`)
- Zone Settings in general (SSL mode, HSTS, etc.)

This is the immediate blocker for WAF work. **Create `CLOUDFLARE_TOKEN_WAF` first.**

### 3.2 Zone Settings Gap

The existing EDGE-candidate token cannot modify SSL mode, min TLS version, HSTS, or security level.
This should be added to `CLOUDFLARE_TOKEN_EDGE` when it is created/rotated, since these are
legitimately part of "edge traffic configuration."

---

## 4. Token Creation Runbook (CF Dashboard Steps)

> **Hard constraint**: Cloudflare API tokens cannot be created via the API. You must use the CF Dashboard.
> These are exact click-by-click instructions. User executes; agent handles vault upload + Worker deploy once values are pasted.

### 4.1 Priority 1: Create `CLOUDFLARE_TOKEN_WAF`

**Unblocks**: WAF rulesets, Bot Management, Firewall Rules, Security Settings

Navigate to: `https://dash.cloudflare.com/profile/api-tokens`

1. Click **Create Token**
2. Click **Create Custom Token** (not a template)
3. Token name: `helix-stax-waf-2026-04-19`
4. Under **Permissions**, add these rows:
   - **Zone** → **Firewall Services** → **Edit**
   - **Zone** → **Zone WAF** → **Edit**
   - **Zone** → **Bot Management** → **Edit**
   - **Zone** → **Zone Settings** → **Edit** *(needed for security_level, browser_check, etc.)*
5. Under **Zone Resources**:
   - Select **Specific zone** → `helixstax.com`
   - Click **Add more** → Select **Specific zone** → `helixstax.net`
6. Under **Client IP Address Filtering**: leave blank (or restrict to your home IP for extra safety)
7. Under **TTL**: set **End Date** to `2026-07-19` (90 days)
8. Click **Continue to summary** → **Create Token**
9. **Copy the token value now** — CF only shows it once
10. Paste below:

```
CLOUDFLARE_TOKEN_WAF value: ___________________________________________
```

**After creation**, give the value to the agent for vault upload and Worker binding.

---

### 4.2 Create `CLOUDFLARE_TOKEN_EDGE`

**Replaces**: `CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_API_TOKEN_INFRA` (which are duplicates)
**Adds**: Zone Settings, SSL/TLS (which current token lacks)

Navigate to: `https://dash.cloudflare.com/profile/api-tokens`

1. Click **Create Token** → **Create Custom Token**
2. Token name: `helix-stax-edge-2026-04-19`
3. Under **Permissions**, add these rows:
   - **Zone** → **DNS** → **Edit**
   - **Zone** → **Zone Settings** → **Edit**
   - **Zone** → **SSL and Certificates** → **Edit**
   - **Zone** → **Page Rules** → **Edit**
   - **Zone** → **Cache Rules** → **Edit**
   - **Zone** → **Transform Rules** → **Edit**
   - **Account** → **Cloudflare Tunnel** → **Edit**
   - **Account** → **Access: Apps and Policies** → **Edit**
4. Under **Zone Resources**:
   - Select **Specific zone** → `helixstax.com`
   - Click **Add more** → Select **Specific zone** → `helixstax.net`
5. Under **TTL**: set **End Date** to `2026-07-19` (90 days)
6. Click **Continue to summary** → **Create Token**
7. Copy the token value

```
CLOUDFLARE_TOKEN_EDGE value: ___________________________________________
```

---

### 4.3 Create `CLOUDFLARE_TOKEN_ADMIN` (break-glass only)

**Purpose**: For operations that no scoped token can handle (e.g., creating new zones, billing changes, account settings).
**Storage**: Do NOT store in the regular vault. Store in your password manager (1Password/Bitwarden) under "CF Break-Glass".

Navigate to: `https://dash.cloudflare.com/profile/api-tokens`

1. Click **Create Token** → **Create Custom Token**
2. Token name: `helix-stax-admin-breakglass-2026-04-19`
3. Under **Permissions**: `All accounts` → **Administrator** → **Read** is NOT sufficient. For full break-glass use **All zones** → all resources → **Edit** plus **Account** → **Administrator** → **Edit**

   Alternatively: Use the **Global API Key** from `https://dash.cloudflare.com/profile/api-tokens` scroll to bottom → **Global API Key** → View. Store this as `CLOUDFLARE_GLOBAL_KEY` in your password manager (NOT in the vault worker — never in automated reach). Rotate annually.

4. Under **TTL**: set **End Date** to `2026-05-19` (30 days — admin tokens rotate faster)
5. Click **Continue to summary** → **Create Token**

> **Security note**: Do not add `CLOUDFLARE_TOKEN_ADMIN` to the secrets-vault Worker ALLOWED_SECRETS.
> This token should never be fetched by automation. Manual break-glass only.

---

### 4.4 Expand `CLOUDFLARE_TOKEN_ANALYTICS` (formerly CLOUDFLARE_API_TOKEN_READONLY)

The existing readonly token works. Enhance it during next rotation (not urgent) to add:
- **Zone** → **Zone Analytics** → **Read**

This closes the 404/403 on `analytics/dashboard`. The token renewal process handles this naturally.

---

## 5. Operation-to-Token Cheat Sheet

**"What token do I use for...?"**

| Operation | Token to Use |
|---|---|
| Add / modify / delete DNS record | `CLOUDFLARE_TOKEN_EDGE` |
| Change SSL mode, min TLS version | `CLOUDFLARE_TOKEN_EDGE` |
| Enable/disable Always Use HTTPS | `CLOUDFLARE_TOKEN_EDGE` |
| Configure HSTS header | `CLOUDFLARE_TOKEN_EDGE` |
| Create/modify Page Rules | `CLOUDFLARE_TOKEN_EDGE` |
| Manage Cloudflare Tunnel (create/delete/route) | `CLOUDFLARE_TOKEN_EDGE` |
| CF Access application CRUD | `CLOUDFLARE_TOKEN_EDGE` |
| Service token creation for Zero Trust | `CLOUDFLARE_TOKEN_EDGE` |
| Create/modify WAF custom rules | `CLOUDFLARE_TOKEN_WAF` |
| Manage WAF rulesets (managed rules, overrides) | `CLOUDFLARE_TOKEN_WAF` |
| Change security level (High/Medium/Low) | `CLOUDFLARE_TOKEN_WAF` |
| Configure Bot Management settings | `CLOUDFLARE_TOKEN_WAF` |
| Enable/configure Firewall Rules | `CLOUDFLARE_TOKEN_WAF` |
| Enable/configure Page Shield | `CLOUDFLARE_TOKEN_WAF` |
| Deploy Workers script | `CLOUDFLARE_TOKEN_WORKERS` |
| Update Workers routes | `CLOUDFLARE_TOKEN_WORKERS` |
| Create/delete KV namespaces | `CLOUDFLARE_TOKEN_WORKERS` |
| Create/delete R2 buckets | `CLOUDFLARE_TOKEN_WORKERS` |
| Deploy secrets-vault Worker | `CLOUDFLARE_TOKEN_WORKERS` |
| Read DNS records (audit, n8n dashboards) | `CLOUDFLARE_TOKEN_ANALYTICS` |
| Read tunnel status | `CLOUDFLARE_TOKEN_ANALYTICS` |
| Read CF Access app list | `CLOUDFLARE_TOKEN_ANALYTICS` |
| Pull zone analytics | `CLOUDFLARE_TOKEN_ANALYTICS` |
| Account-level admin (new zones, billing) | `CLOUDFLARE_TOKEN_ADMIN` (break-glass, from password manager) |

---

## 6. Vault Integration Procedure

Once the user creates a token and pastes the value, execute these steps:

### 6.1 Upload to Secrets Store

```bash
# Replace VALUE with the actual token value
npx wrangler secrets-store secret create 76b8b700e1a544659920dc3a843f9626 \
  --name CLOUDFLARE_TOKEN_WAF \
  --value "VALUE" \
  --scopes "workers" \
  --remote

npx wrangler secrets-store secret create 76b8b700e1a544659920dc3a843f9626 \
  --name CLOUDFLARE_TOKEN_EDGE \
  --value "VALUE" \
  --scopes "workers" \
  --remote
```

### 6.2 Worker Allowlist Update

Add entries to `src/index.ts` ALLOWED_SECRETS Set and `wrangler.jsonc` secrets_store_secrets array:

**src/index.ts** — add to ALLOWED_SECRETS:
```typescript
  'CLOUDFLARE_TOKEN_WAF',
  'CLOUDFLARE_TOKEN_EDGE',
  'CLOUDFLARE_TOKEN_WORKERS',    // rename from CLOUDFLARE_API_TOKEN_DEPLOY
  'CLOUDFLARE_TOKEN_ANALYTICS',  // rename from CLOUDFLARE_API_TOKEN_READONLY
```

**wrangler.jsonc** — add bindings:
```jsonc
{"binding": "CLOUDFLARE_TOKEN_WAF", "store_id": "76b8b700e1a544659920dc3a843f9626", "secret_name": "CLOUDFLARE_TOKEN_WAF"},
{"binding": "CLOUDFLARE_TOKEN_EDGE", "store_id": "76b8b700e1a544659920dc3a843f9626", "secret_name": "CLOUDFLARE_TOKEN_EDGE"},
```

### 6.3 Deploy Worker

```bash
cd "C:/Users/MSI LAPTOP/HelixStax/shared/cloudflare-workers/secrets-vault"
npx wrangler deploy
```

### 6.4 Smoke Test

```bash
VAULT="https://secrets-vault.helixstax.workers.dev"
MCP_TOKEN=$(bash ~/.claude/scripts/fetch-secret.sh MCP_AUTH_TOKEN)

# Verify WAF token resolves
curl -s -X POST "$VAULT/mcp" \
  -H "Authorization: Bearer $MCP_TOKEN" \
  -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"get_secret","arguments":{"name":"CLOUDFLARE_TOKEN_WAF"}}}' \
  | python3 -c "import sys,json; r=json.load(sys.stdin); print('OK' if 'cfut_' in r.get('result',{}).get('content',[{}])[0].get('text','') else 'FAIL')"

# Test the token actually hits WAF API
WAF_TOKEN=$(bash ~/.claude/scripts/fetch-secret.sh CLOUDFLARE_TOKEN_WAF)
curl -s -o /dev/null -w "%{http_code}" \
  -H "Authorization: Bearer $WAF_TOKEN" \
  "https://api.cloudflare.com/client/v4/zones/5a66e66839972aa4bb7f2f62c18cdf84/rulesets"
# Expect: 200
```

---

## 7. Cleanup Procedure (after new tokens confirmed working)

### 7.1 Revoke `CLOUDFLARE_API_TOKEN_INFRA`

This is a duplicate of `CLOUDFLARE_API_TOKEN`. Once `CLOUDFLARE_TOKEN_EDGE` is confirmed:

1. In CF Dashboard: `https://dash.cloudflare.com/profile/api-tokens`
2. Find the token that matches the `CLOUDFLARE_API_TOKEN_INFRA` / `CLOUDFLARE_API_TOKEN` value
3. Click the three-dot menu → **Roll** (this creates a new token with same permissions) OR **Revoke**
4. Since both keys hold the same value, revoking one revokes both — confirm `CLOUDFLARE_TOKEN_EDGE` is working first, then revoke

5. Remove from vault:
```bash
# List to find the secret IDs
npx wrangler secrets-store secret list 76b8b700e1a544659920dc3a843f9626 --remote

# Delete the old duplicate entries (replace SECRET_ID with actual IDs)
npx wrangler secrets-store secret delete 76b8b700e1a544659920dc3a843f9626 --secret-id SECRET_ID_INFRA --remote
```

6. Remove from `wrangler.jsonc` bindings:
   - Delete the `CLOUDFLARE_API_TOKEN_INFRA` entry
   - Keep `CLOUDFLARE_API_TOKEN` binding until all callers are migrated, then remove

7. Remove from `src/index.ts` ALLOWED_SECRETS after migration period

### 7.2 Remove `CLOUDFLARE_FULL_API`

This is a Cloudflare **Origin CA Key** (cfk_ prefix), not an API token. It should not be in the API token vault.

```bash
# Remove from vault
npx wrangler secrets-store secret list 76b8b700e1a544659920dc3a843f9626 --remote
# Find CLOUDFLARE_FULL_API entry, get its ID
npx wrangler secrets-store secret delete 76b8b700e1a544659920dc3a843f9626 --secret-id SECRET_ID_FULL --remote
```

Remove from `src/index.ts` ALLOWED_SECRETS and `wrangler.jsonc` bindings.

If you need this Origin CA Key for automation, re-add it as `CLOUDFLARE_ORIGIN_CA_KEY` with a comment explaining its purpose (used to sign Origin CA certificates, NOT for CF API access).

---

## 8. Rotation Schedule

| Token | Rotation Cadence | Next Due | Notes |
|---|---|---|---|
| `CLOUDFLARE_TOKEN_EDGE` | 90 days | 2026-07-19 | Create with expiry date for enforcement |
| `CLOUDFLARE_TOKEN_WAF` | 90 days | 2026-07-19 | Create with expiry date for enforcement |
| `CLOUDFLARE_TOKEN_WORKERS` | 90 days | 2026-07-19 | Currently `CLOUDFLARE_API_TOKEN_DEPLOY` |
| `CLOUDFLARE_TOKEN_ANALYTICS` | 180 days | 2026-10-19 | Read-only, lower risk |
| `CLOUDFLARE_TOKEN_ADMIN` | 30 days | 2026-05-19 | Break-glass — not in vault, in password manager |

### Rotation Procedure

For each token:

1. Create new token in CF Dashboard with same permissions + new expiry (see §4 for permission lists)
2. Upload new value to Secrets Store (the `secret update` command updates in-place)
3. Update Worker binding if name changes
4. Deploy Worker
5. Smoke test (see §6.4)
6. Revoke old token in CF Dashboard
7. Update **Last audited** date at top of this document

```bash
# Update existing secret in-place (find secret ID first)
npx wrangler secrets-store secret list 76b8b700e1a544659920dc3a843f9626 --remote

npx wrangler secrets-store secret update 76b8b700e1a544659920dc3a843f9626 \
  --secret-id <ID> \
  --value "new-token-value" \
  --remote
```

---

## 9. Recovery Procedure (Lost or Expired Token)

If a token stops working or is lost:

1. Identify the token from the cheat sheet (§5) — which operation is failing?
2. Check CF Dashboard if the token expired: `https://dash.cloudflare.com/profile/api-tokens`
3. Create replacement token per §4 (same permissions, new expiry)
4. Update vault per §6
5. If `CLOUDFLARE_TOKEN_EDGE` is lost: fall back to running DNS operations via CF Dashboard manually until replaced (do NOT skip DNS operations while waiting for the token — use UI)
6. If `CLOUDFLARE_TOKEN_WAF` is lost: WAF rules cannot be modified via automation until replaced; all existing WAF rules remain active (no security regression, just no automation)

---

## 10. Current State Snapshot (2026-04-19)

| Vault Key | CF Token Status | Maps To | Action |
|---|---|---|---|
| `CLOUDFLARE_API_TOKEN` | Active, no expiry | `CLOUDFLARE_TOKEN_EDGE` candidate | Rotate → expand scope → rename |
| `CLOUDFLARE_API_TOKEN_INFRA` | Active, IDENTICAL to above | Duplicate | Revoke after EDGE is created |
| `CLOUDFLARE_API_TOKEN_DEPLOY` | Active, Workers-only | `CLOUDFLARE_TOKEN_WORKERS` | Rename + expand to KV/R2 |
| `CLOUDFLARE_API_TOKEN_READONLY` | Active, DNS/Tunnel/Access read | `CLOUDFLARE_TOKEN_ANALYTICS` | Rename + add Zone Analytics scope |
| `CLOUDFLARE_FULL_API` | 401 — is an Origin CA Key (cfk_), NOT an API token | Misclassified | Remove from vault; re-add as `CLOUDFLARE_ORIGIN_CA_KEY` if needed |
| `CLOUDFLARE_TOKEN_WAF` | Missing — needs creation | WAF/Security | **Create first** — unblocks current work |
| `CLOUDFLARE_TOKEN_EDGE` | Missing — needs creation | DNS/Zone/SSL/Tunnel/Access | Create to replace the INFRA duplicate |

---

## 11. Security Notes

- All tokens are stored in CF Secrets Store (`76b8b700e1a544659920dc3a843f9626`) — encrypted at rest, audit-logged
- The secrets-vault Worker allowlist (`ALLOWED_SECRETS`) controls which tokens automation can fetch
- `CLOUDFLARE_TOKEN_ADMIN` must NEVER be added to ALLOWED_SECRETS — manual break-glass only
- Token values are never logged by the secrets-vault Worker (observability is disabled)
- Constant-time comparison in the Worker prevents timing oracle attacks on the auth token
- All tokens should have explicit expiry dates set in CF Dashboard to enforce rotation
- CF does not support programmatic token creation — this is a hard platform constraint, not a gap in this runbook
