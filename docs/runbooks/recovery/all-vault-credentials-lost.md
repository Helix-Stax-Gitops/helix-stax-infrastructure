# Recovery: All Vault Credentials Lost

**Scenario**: The CF Secrets Store (`secrets-vault.helixstax.workers.dev`) has been wiped, corrupted, or made inaccessible. Every secret the platform uses at runtime — DB passwords, API tokens, OIDC client secrets, SMTP credentials, Zitadel admin — is unretrievable from its canonical location.

**Severity**: P0 — Platform continues running on cached/injected secrets, but NO rotations, deploys, or new consumers can succeed until rebuilt.

**RTO target**: 2 hours (restore from backups) or 8 hours (full rebuild from scratch)
**RPO target**: Varies — last successful secret write to any out-of-band backup

---

## Symptoms

- `wrangler secret list --name secrets-vault` returns empty or 500
- Workers that read from the vault return 500 errors
- New deploys fail on "missing secret" errors
- `curl https://secrets-vault.helixstax.workers.dev/health` returns non-200

---

## Prerequisites

- CF Admin Token (see [cf-admin-token-lost.md](cf-admin-token-lost.md) if also missing — but this becomes a chicken-and-egg problem)
- Offline password manager (1Password, Bitwarden, KeePass) with all critical secrets duplicated
- Access to external systems where each secret can be regenerated (Hetzner, CF Dashboard, GitLab, DB admin, Zitadel console)
- Last known vault export (if quarterly dump to B2 was scheduled) — `[NEEDS USER INPUT]: confirm vault export schedule exists`

---

## Diagnosis

1. Is the Worker itself broken or is the KV namespace gone?
   ```bash
   curl -v https://secrets-vault.helixstax.workers.dev/health
   wrangler kv:namespace list | grep -i secret
   ```
2. Is it a CF account issue (billing, suspended)?
   - Check `https://dash.cloudflare.com/{account_id}/billing` for suspended services
   - If suspended → see [cloudflare-account-compromise.md](cloudflare-account-compromise.md)
3. How many secrets were affected?
   ```bash
   wrangler secret list --name secrets-vault 2>&1 | wc -l
   ```
4. Is there an offline vault export?
   - Look for `helix-stax-vault-export-*.age` in `b2://helix-stax-backups/vault/`
   - Look for local `~/vault-backups/`

---

## Recovery procedure

### Path A — Restore from offline export

1. Download the most recent export:
   ```bash
   b2 download-file-by-name helix-stax-backups vault/latest.age /tmp/vault.age
   ```
2. Decrypt with the age identity:
   ```bash
   age --decrypt -i age-key.txt /tmp/vault.age > /tmp/vault.json
   ```
3. Replay into CF Secrets Store:
   ```bash
   jq -r 'to_entries[] | "echo \(.value|@sh) | wrangler secret put \(.key) --name secrets-vault"' /tmp/vault.json | bash
   ```
4. Verify count matches expected:
   ```bash
   wrangler secret list --name secrets-vault | wc -l
   ```

### Path B — Rebuild from canonical sources

Every secret must be regenerated at its source system, then re-stored. This is the longest path but guarantees no stale secrets.

Priority order (get the platform running first, non-critical later):

**Tier 1 — platform-breaking (must restore in first 30 min)**
- `HCLOUD_TOKEN` — Hetzner Cloud Console → Security → API Tokens
- `CF_ADMIN_TOKEN` — CF Dashboard → My Profile → API Tokens (see [cf-admin-token-lost.md](cf-admin-token-lost.md))
- `GITLAB_ROOT_PAT` — GitLab VPS via `gitlab-rails runner` (see [gitlab-root-pat-lost.md](gitlab-root-pat-lost.md))
- `AGE_IDENTITY` — regenerate via `age-keygen -o -`
- Zitadel admin password — Zitadel console → Settings (if locked out, see [admin-lockout-recovery.md](../infra/admin-lockout-recovery.md))

**Tier 2 — service-breaking (restore in 2 hours)**
- CNPG Postgres superuser password — `kubectl -n cnpg-system get cluster helix-apps -o yaml` — rotate via Postgres itself
- MinIO access key / secret key — MinIO console → Identity → Service Accounts
- Valkey AUTH password — regenerate, SealedSecret re-create
- MongoDB root password — `mongosh` → `db.changeUserPassword()`
- Harbor admin password — Harbor UI → Users → admin → reset
- Devtron admin password — `kubectl -n devtroncd get secret devtron-secret -o yaml`
- B2 application key — Backblaze console → App Keys

**Tier 3 — integration-breaking (restore in 24 hours)**
- SMTP credentials (Postal, SendGrid, or current provider)
- OIDC client secrets for each Zitadel-protected app
- n8n credential store (each credential re-entered in n8n UI)
- Stripe / Telnyx / ClickUp / GitHub MCP tokens
- Social OAuth app secrets (Postiz)

For each secret:
1. Regenerate at source
2. `wrangler secret put $NAME --name secrets-vault`
3. Update consumers (SealedSecrets re-create, Helm upgrade, restart affected pods)

---

## Verification

1. Count matches expectation:
   ```bash
   wrangler secret list --name secrets-vault | jq length
   # Compare against the documented expected count in reference_secrets_inventory.md
   ```
2. Platform-critical pods healthy:
   ```bash
   kubectl get pods -A | grep -vE "Running|Completed"
   ```
3. Smoke-test one secret per tier via its consumer (Git push works, DB query succeeds, SMTP sends test email).

---

## Post-recovery

- **audience::compliance** — This is a mass rotation event. Log every regenerated secret in `credential-rotation-log.md`.
- Set up automated weekly vault exports to B2 if not already in place — this event should not be recoverable only via "rebuild from scratch."
- Schedule a DR drill within 14 days to validate Path A end-to-end.
- Review access controls on the vault — who could have wiped it? Add audit logging if missing.

---

## Related runbooks

- [cf-admin-token-lost.md](cf-admin-token-lost.md) — Tier 1 sub-procedure
- [gitlab-root-pat-lost.md](gitlab-root-pat-lost.md) — Tier 1 sub-procedure
- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — If CF is the root cause
- [sealed-secrets-sealing-key-lost.md](sealed-secrets-sealing-key-lost.md) — If re-sealing also needed
