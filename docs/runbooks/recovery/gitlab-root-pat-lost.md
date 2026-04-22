# Recovery: All GitLab Root PATs Revoked Or Lost

**Scenario**: Every `GITLAB_ROOT_PAT` in the vault is invalid (expired, revoked, rotated-and-lost). The GitLab root account is API-only (no password login), so no interactive UI fallback exists. CI/CD, ArgoCD, Backstage, and automation can no longer authenticate to push/pull from GitLab.

**Severity**: P1 — Platform continues to run, but git operations and deploys are blocked.

**RTO target**: 30 minutes
**RPO target**: 0 — no data loss

---

## Symptoms

- `git push` to `platform.helixstax.net` returns `HTTP Basic: Access denied`
- ArgoCD sync fails with `authentication required`
- n8n workflows that push to GitLab return 401
- `curl -H "PRIVATE-TOKEN: $GITLAB_ROOT_PAT" https://platform.helixstax.net/api/v4/user` returns 401

---

## Prerequisites

- SSH access to the GitLab origin VPS (OVH, `15.204.119.241` — `[NEEDS USER INPUT]: confirm current IP`)
- sudo on the GitLab VPS (required to run `gitlab-rails runner`)
- CF Secrets Store write access to store the new PAT

---

## Diagnosis

1. Confirm all known PATs are dead:
   ```bash
   for name in GITLAB_ROOT_PAT GITLAB_ROOT_PAT_CICD GITLAB_ROOT_PAT_BACKUP; do
     TOKEN=$(wrangler secret get $name --name secrets-vault 2>/dev/null)
     echo -n "$name: "
     curl -s -o /dev/null -w "%{http_code}\n" -H "PRIVATE-TOKEN: $TOKEN" \
       https://platform.helixstax.net/api/v4/user
   done
   ```
   - 200 = still works, no action needed
   - 401 / 403 = dead, continue

2. Check CF Access for git push route:
   ```bash
   curl -H "cf-access-client-id: $CF_CLIENT_ID" -H "cf-access-client-secret: $CF_CLIENT_SECRET" \
     https://platform.helixstax.net/api/v4/version
   ```
   If this returns 401 too, the issue is CF Access Service Token — see [cf-access-token-compromise.md](cf-access-token-compromise.md).

---

## Recovery procedure

1. SSH to the GitLab VPS:
   ```bash
   ssh -i ~/.ssh/helix-stax ubuntu@15.204.119.241
   ```
2. Generate a new root PAT using `gitlab-rails`:
   ```bash
   sudo gitlab-rails runner - <<'RUBY'
   user = User.find_by_username('root')
   token = user.personal_access_tokens.create(
     scopes: [:api, :read_repository, :write_repository, :admin_mode],
     name: "ROOT PAT - $(date +%Y%m%d) - emergency",
     expires_at: 90.days.from_now
   )
   token.set_token
   token.save!
   puts "TOKEN: #{token.token}"
   RUBY
   ```
3. Capture the output token (starts with `glpat-`). It is only shown once.
4. Store in CF Secrets Store:
   ```bash
   echo "glpat-NEW_TOKEN_VALUE" | wrangler secret put GITLAB_ROOT_PAT --name secrets-vault
   ```
5. Verify the new PAT works:
   ```bash
   curl -H "PRIVATE-TOKEN: glpat-NEW_TOKEN_VALUE" \
     https://platform.helixstax.net/api/v4/user | jq .username
   # Expected: "root"
   ```
6. Update dependent services to pick up the new token:
   ```bash
   # ArgoCD git credential
   kubectl -n argocd delete secret argocd-git-credentials
   kubectl -n argocd create secret generic argocd-git-credentials \
     --from-literal=username=root \
     --from-literal=password=glpat-NEW_TOKEN_VALUE
   kubectl -n argocd rollout restart deployment argocd-repo-server
   ```
7. Revoke ALL previous root PATs via the new one:
   ```bash
   curl -H "PRIVATE-TOKEN: glpat-NEW_TOKEN_VALUE" \
     https://platform.helixstax.net/api/v4/personal_access_tokens?user_id=1 \
     | jq '.[] | select(.name | startswith("ROOT PAT") | not) | .id' \
     | xargs -I {} curl -X DELETE -H "PRIVATE-TOKEN: glpat-NEW_TOKEN_VALUE" \
       https://platform.helixstax.net/api/v4/personal_access_tokens/{}
   ```

---

## Verification

1. Git push works from workstation:
   ```bash
   git push origin HEAD
   ```
2. ArgoCD syncs successfully:
   ```bash
   argocd app sync --grpc-web all
   ```
3. Only the new PAT is listed:
   ```bash
   curl -H "PRIVATE-TOKEN: $NEW_PAT" \
     https://platform.helixstax.net/api/v4/personal_access_tokens?user_id=1 | jq '.[].name'
   ```

---

## Post-recovery

- **audience::compliance** — Log the rotation in `credential-rotation-log.md`. Mark: cause = lost, not compromise.
- Set a calendar reminder 60 days out to rotate again before 90-day expiry.
- If the loss was due to a leak (token visible in logs, transcript, screenshot), treat as a security incident — see [security-incident-activation.md](security-incident-activation.md).
- Consider switching to a project deploy token for ArgoCD (narrower scope than root PAT).

---

## Related runbooks

- [cf-access-token-compromise.md](cf-access-token-compromise.md) — If CF Access is the actual failure
- [gitlab-origin-vps-dies.md](gitlab-origin-vps-dies.md) — If the VPS itself is unreachable
- [credential-rotation-log.md](../credential-rotation-log.md) — Audit log
- [git-cf-access-setup.md](../git-cf-access-setup.md) — Full git auth setup reference
