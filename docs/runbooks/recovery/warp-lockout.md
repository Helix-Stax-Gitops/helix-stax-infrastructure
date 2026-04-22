# Recovery: WARP Locks Admin Out

**Scenario**: Wakeem's workstation cannot authenticate to CF Zero Trust / WARP — device unenrolled, session expired and cannot renew, CF Access policy misconfigured to exclude the device, or Zitadel IdP (if federated) is down. Vault UI, platform.helixstax.net, and other CF Access-protected apps all return "Access denied."

**Severity**: P1 — Admin cannot reach protected infrastructure without alternative path.

**RTO target**: 15 minutes
**RPO target**: 0

---

## Symptoms

- WARP client shows "Not connected" or "Authentication failed"
- `cloudflared access login <URL>` opens browser; browser returns "Access denied"
- `curl -H "cf-access-jwt-assertion: $JWT" ...` returns 401 with old JWT
- All Access-protected apps (vault UI, GitLab via CF Access, internal Grafana admin) return Access blocked page

---

## Prerequisites

- CF Dashboard login (NOT dependent on WARP — dashboard uses separate CF account auth)
- Access to admin email for password reset flows
- Service token fallback (`CF_ACCESS_CLIENT_ID` + `CF_ACCESS_CLIENT_SECRET`) — works from any device
- Zitadel admin access (if Access is federated via Zitadel OIDC)

---

## Diagnosis

1. Identify which layer is broken:
   - WARP itself (Zero Trust device enrollment)?
   - CF Access policy (allow list)?
   - Upstream IdP (Zitadel)?
2. Test each layer:
   ```bash
   # WARP tunnel
   curl https://engage.cloudflareclient.com/v0a1922/reg | head
   # CF Access JWT
   cloudflared access token --app=https://platform.helixstax.net
   # IdP
   curl https://zitadel.helixstax.net/.well-known/openid-configuration | jq .issuer
   ```
3. Check CF Access logs for your recent attempt:
   - Dashboard → Zero Trust → Logs → Access → filter by email

---

## Recovery procedure

### Path A — WARP device unenrolled / session expired

1. Open WARP client → Settings → Account → Log out.
2. Log back in via Zero Trust team domain (`helix-stax.cloudflareaccess.com` or similar).
3. Complete SSO flow through Zitadel.
4. Test:
   ```bash
   cloudflared access login https://platform.helixstax.net
   ```

### Path B — CF Access policy excludes device

1. Log in to CF Dashboard (dashboard auth is independent of WARP).
2. Zero Trust → Access → Applications → find the affected app.
3. Edit the policy:
   - Confirm your email is in the `include` list
   - Confirm device posture rule (if any) passes for your current device
   - Check the `require` clause (MFA, country, gateway account) — all must pass
4. Save. Test again.

### Path C — Fallback via Service Token (immediate unblock)

Service tokens bypass WARP/device requirements. Use for emergency access:

1. Fetch the service token from CF Secrets Store:
   ```bash
   CF_CLIENT_ID=$(wrangler secret get CF_ACCESS_CLIENT_ID --name secrets-vault)
   CF_CLIENT_SECRET=$(wrangler secret get CF_ACCESS_CLIENT_SECRET --name secrets-vault)
   ```
2. Use in curl:
   ```bash
   curl -H "cf-access-client-id: $CF_CLIENT_ID" \
        -H "cf-access-client-secret: $CF_CLIENT_SECRET" \
        https://platform.helixstax.net/api/v4/version
   ```
3. For git operations:
   ```bash
   git -c http.extraHeader="cf-access-client-id: $CF_CLIENT_ID" \
       -c http.extraHeader="cf-access-client-secret: $CF_CLIENT_SECRET" \
       push origin HEAD
   ```
4. Use service token only while the root-cause fix is in progress. Revert to normal auth ASAP.

### Path D — Zitadel IdP down

If CF Access is federated to Zitadel and Zitadel is unreachable:
1. Check Zitadel pod status:
   ```bash
   kubectl -n zitadel get pods
   ```
2. If Zitadel is down, see [apps-cluster-cp-node-dies.md](apps-cluster-cp-node-dies.md) or [cluster-wide-rollback.md](cluster-wide-rollback.md) depending on the root cause.
3. As an interim measure, add a CF Access "One-time PIN" login method to the affected Access app:
   - Dashboard → Zero Trust → Settings → Authentication → add OTP provider
   - Edit the Access app's policy to allow email-OTP as a fallback
   - Works without IdP; user gets OTP via email instead

### Path E — Bypass CF Access entirely (emergency only)

For apps that absolutely must be reachable without WARP / Access:
1. Temporarily remove the Access application in CF Dashboard.
2. Traffic hits the tunnel directly — no auth in front.
3. **This exposes the app to anyone who knows the URL.** Only acceptable for brief periods under close supervision.
4. Restore the Access application once root cause is fixed.

---

## Verification

1. `cloudflared access login` succeeds and returns JWT.
2. Protected app loads in browser without Access block page.
3. Git push / pull works from workstation.
4. Service token (if used) is revoked after emergency:
   ```bash
   # If service token was newly issued for emergency, rotate it per cf-access-token-compromise.md
   ```

---

## Post-recovery

- **audience::compliance** — Log lockout and resolution path. If service token was used emergency, note whether it was a pre-existing token or a newly-issued one.
- Review Access policies — were they overly strict (e.g., country lock that now blocks legitimate travel)?
- Ensure a documented emergency service token exists in the vault with clear usage guidelines.
- Verify offline copy of service token credentials exists (password manager, paper) for scenarios where vault itself is unreachable.
- Test WARP enrollment flow on a secondary device — you should have at least one backup enrolled device.

---

## Related runbooks

- [cf-access-token-compromise.md](cf-access-token-compromise.md) — If service token must be rotated post-use
- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — If lockout is hostile
- [admin-lockout-recovery.md](../infra/admin-lockout-recovery.md) — SSH-level admin lockout (different scope)
