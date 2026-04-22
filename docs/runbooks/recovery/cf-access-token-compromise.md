# Recovery: Cloudflare Access Service Token Compromise

**Scenario**: A CF Access Service Token (pair: `cf-access-client-id` + `cf-access-client-secret`) used to reach protected apps (GitLab at `platform.helixstax.net`, internal Grafana, vault UI) has been exposed in logs, a leaked transcript, a screenshot, or an errant git commit. The token grants machine access bypassing Zitadel — every request with this token is trusted.

**Severity**: P1 — Active attack path if attacker captured the token.

**RTO target**: 15 minutes to rotate, 1 hour to purge all usage sites
**RPO target**: 0

---

## Symptoms

- Token value visible in: git history, chat logs, screenshot, browser DevTools paste, error message committed to a public repo
- CF Access dashboard shows unfamiliar source IPs for the service token (Analytics → Access → Service tokens)
- Any automation that used the old token will fail after rotation — expected

---

## Prerequisites

- CF Admin Token (scope: `Access: Service Tokens — Edit`)
- List of all places the old token was used (build systems, CronJobs, local scripts)
- CF Account ID and the target Access Application ID (zone `helixstax.net`)

---

## Diagnosis

1. Confirm the token is actually exposed (not just suspected):
   - Search git history: `git log --all -p -S "cf-access-client-secret"` from the exposure point
   - Check browser history, Slack/RC uploads, screen recordings
2. List existing service tokens:
   ```bash
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/access/service_tokens" \
     | jq '.result[] | {name, client_id, expires_at}'
   ```
3. Identify which token was exposed by matching the `client_id` (the `secret` is not retrievable — always rotate if uncertain).

---

## Recovery procedure

**This is a rotate-before-investigate scenario. Rotate first, then do forensics.**

1. Rotate the compromised service token (generates a new secret, keeps same client_id):
   ```bash
   curl -X POST \
     -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/access/service_tokens/$TOKEN_UUID/rotate" \
     | jq
   ```
   Output contains the new `client_secret`. Capture it.

2. Store the new secret in CF Secrets Store:
   ```bash
   echo "NEW_SECRET_VALUE" | wrangler secret put CF_ACCESS_CLIENT_SECRET --name secrets-vault
   ```
   `CF_ACCESS_CLIENT_ID` does not change.

3. Update all consumers of the old token:
   - **Workstation** — `~/.config/helix-stax/cf-access.env`
   - **ArgoCD** — `kubectl -n argocd edit secret argocd-git-credentials` → restart repo-server
   - **Devtron CD** — git account credential panel
   - **Local build scripts** — `.env` files, `ansible-vault` encrypted files
   - **Workers** bound to the token — re-deploy
4. Verify each consumer works with the new secret (see Verification).
5. Within 5 minutes of the first consumer being updated, invalidate the old token system-wide:
   ```bash
   # Rotation endpoint already invalidated the old secret.
   # If you want to delete the token entirely (new UUID + secret):
   curl -X DELETE -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/access/service_tokens/$TOKEN_UUID"
   ```

6. Check CF Access logs for any usage of the old token between exposure and rotation:
   - Dashboard → Zero Trust → Logs → Access → filter by Service Token name
   - Flag unexpected source IPs for the incident report

---

## Verification

1. Old secret fails:
   ```bash
   curl -H "cf-access-client-id: $CLIENT_ID" -H "cf-access-client-secret: OLD_SECRET" \
     https://platform.helixstax.net/api/v4/version
   # Expected: 401 or Access-blocked HTML
   ```
2. New secret works:
   ```bash
   curl -H "cf-access-client-id: $CLIENT_ID" -H "cf-access-client-secret: $NEW_SECRET" \
     https://platform.helixstax.net/api/v4/version
   # Expected: 200 + JSON
   ```
3. All known consumers (ArgoCD, n8n, Devtron) pass their next automation run.

---

## Post-recovery

- **audience::compliance** — Log in `credential-rotation-log.md`. Cause: compromise. Severity: P1. Attach evidence of exposure.
- File an incident record — see [security-incident-activation.md](security-incident-activation.md).
- Review access logs for 72 hours prior to exposure AND 72 hours after (to catch pre-rotation misuse).
- If the exposure was in git: squash/purge history with `git filter-repo` and force-push; notify all collaborators to re-clone.
- Consider adding IP allowlist to the service token (CF Access Application → policy → require source IP) if the token has a known caller.

---

## Related runbooks

- [cf-admin-token-lost.md](cf-admin-token-lost.md) — Different system (API token vs. Access token)
- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — If the account itself is compromised
- [security-incident-activation.md](security-incident-activation.md) — For the broader incident response
- [git-cf-access-setup.md](../git-cf-access-setup.md) — Full CF Access setup reference
