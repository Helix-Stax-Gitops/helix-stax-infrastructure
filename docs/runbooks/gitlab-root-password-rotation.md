# GitLab Root Password Rotation — OVH "origin"

**Status**: PREP — not executed. User must review and authorize each destructive step.
**Created**: 2026-04-19
**Reason**: `gitlab_root_password` was hardcoded in `ansible/playbooks/install-gitlab.yml` (line 34) with a plaintext 32-character value. Although never committed to git history (verified via `git log -S`), the value must be treated as a breach credential and rotated before any use on the origin instance.
**Related**: `docs/runbooks/credential-rotation-checklist.md`, `docs/runbooks/secrets-management.md`

> **Placeholder note**: This runbook uses `<LEAKED_GITLAB_ROOT_HEX_32>` and
> `<LEAKED_OS_ROOT_12CHAR>` as placeholders for the two compromised literal values.
> Do NOT substitute the actual values into this committed file. When running a
> `git filter-repo --replace-text` (Section 3), the operator looks up the actual
> literals out-of-band (from the PF-1 security handoff, incident ticket, or the
> original untracked playbook backup) and supplies them directly to the
> replace-text input file in `/tmp/`, not in any file committed to this repo.

---

## Background

Two credentials are in scope for this runbook:

| Credential | Old value location | Old value status | New secret name |
|---|---|---|---|
| GitLab root password | `ansible/playbooks/install-gitlab.yml:34` (working tree only; never committed) | Treat as compromised; rotate before first use | `GITLAB_ROOT_PASSWORD_INITIAL` |
| OVH box root OS password | Shared in chat with orchestrator | Compromised; rotate at first SSH session | `ORIGIN_ROOT_EMERGENCY_PWD` |

Both new values were generated locally via `openssl rand` and are staged in `C:/Users/MSI LAPTOP/HelixStax/.secrets-staging/` (local only, never committed — `.secret` is in the infra repo `.gitignore`). User must upload them to the Cloudflare secrets-vault before GitLab install and before next SSH session, respectively.

> **Why the new secrets are not printed in any log**: Security policy. The values are in files with `0600` permissions on the user's machine. Use `cat <path>` only when actively copying into the vault.

---

## Section 1 — Pre-rotation inventory (where the old GitLab password could appear)

Verified on `2026-04-19` against the working tree and git history:

| Location | Search | Result |
|---|---|---|
| Working tree of `helix-stax-infrastructure/` | `rg -- "$OLD_GL"` (literal out-of-band) | 1 hit (now removed by devops-engineer) |
| Full git history of `helix-stax-infrastructure/` | `git log --all -S "$OLD_GL"` | 0 hits |
| Working tree of `shared/` | `rg ...` | 0 hits |
| `helix-stax-infrastructure/backup/` | `rg ...` | 0 hits |
| `helix-stax-infrastructure/docs/` | `rg ...` | 0 hits |

**Conclusion**: Because the playbook file was **untracked** at the time of discovery, the password never entered git history. **No `git filter-repo` rewrite is required.** The Section 3 filter-repo procedure below is kept for the hypothetical case that the password is later found in history during a deeper audit.

Manual verification before destructive action (operator reads the literal from
the out-of-band PF-1 handoff, paste each into the `read -rs` prompt below —
the value never enters shell history or this runbook):

```bash
cd helix-stax-infrastructure
read -rs -p "Leaked GitLab literal: " OLD_GL && echo

git log --all --source --remotes -S "$OLD_GL" --oneline
# Expected output: (empty)
# If ANY commit SHAs appear, switch to Section 3 (history rewrite) before continuing.

git ls-files --error-unmatch ansible/playbooks/install-gitlab.yml
# Expected output: error: pathspec ... did not match any file(s) known to git
# (file was untracked at the time of incident)

rg --fixed-strings -- "$OLD_GL" .
# Expected output: (empty)

unset OLD_GL
```

---

## Section 2 — Rotation (standard path; no history rewrite needed)

### Step 2.1 — Upload new secrets to Cloudflare Secrets Store

The user must do this on their workstation. Do NOT echo values to chat, logs, or commit messages.

```bash
# The three secrets staged locally during PF-1 prep:
ls -la ~/HelixStax/.secrets-staging/
# -rw------- GITLAB_ROOT_PASSWORD_INITIAL.secret
# -rw------- ORIGIN_ROOT_EMERGENCY_PWD.secret
# -rw------- RESTIC_PASSWORD_ORIGIN.secret

# Upload each to Cloudflare Secrets Store (id: 76b8b700e1a544659920dc3a843f9626)
# Option A: via Cloudflare dashboard → Workers & Pages → Secrets Store
# Option B: via wrangler CLI (requires wrangler 3.98+ with secrets-store support):
cat ~/HelixStax/.secrets-staging/GITLAB_ROOT_PASSWORD_INITIAL.secret \
  | wrangler secrets-store secret create \
      --store-id 76b8b700e1a544659920dc3a843f9626 \
      --name GITLAB_ROOT_PASSWORD_INITIAL \
      --value -

cat ~/HelixStax/.secrets-staging/ORIGIN_ROOT_EMERGENCY_PWD.secret \
  | wrangler secrets-store secret create \
      --store-id 76b8b700e1a544659920dc3a843f9626 \
      --name ORIGIN_ROOT_EMERGENCY_PWD \
      --value -

cat ~/HelixStax/.secrets-staging/RESTIC_PASSWORD_ORIGIN.secret \
  | wrangler secrets-store secret create \
      --store-id 76b8b700e1a544659920dc3a843f9626 \
      --name RESTIC_PASSWORD_ORIGIN \
      --value -
```

After upload, verify each is accessible through the worker (once deployed):

```bash
curl -H "Authorization: Bearer $MCP_AUTH_TOKEN" \
  -d '{"method":"get_secret","args":["GITLAB_ROOT_PASSWORD_INITIAL"]}' \
  https://secrets-vault.helixstax.workers.dev/rpc
# Expected: the 64-char base64 password value (not an error message)
```

Delete the staging files ONLY after confirming the vault has them:

```bash
shred -u ~/HelixStax/.secrets-staging/*.secret
rmdir ~/HelixStax/.secrets-staging
```

### Step 2.2 — Deploy the updated secrets-vault Worker

```bash
cd shared/cloudflare-workers/secrets-vault
# Review the PF-6 commits first:
git log --oneline feat/origin-gitlab-allowlist
# dcc19f2 chore: baseline secrets-vault worker
# 184c6f3 feat(secrets-vault): allowlist entries for origin gitlab deploy

# Deploy (requires user approval — not yet run):
wrangler deploy

# Post-deploy verification:
curl -H "Authorization: Bearer $MCP_AUTH_TOKEN" \
  -d '{"method":"list_secrets"}' \
  https://secrets-vault.helixstax.workers.dev/rpc | jq .
# Expected: JSON array containing all 27 names (16 original + 11 new)
```

### Step 2.3 — Rotate OS root password on OVH origin (`15.204.119.241`)

The chat-leaked root password `<LEAKED_OS_ROOT_12CHAR>` must be replaced before any production workload lands on this box.

```bash
# On first successful SSH session (currently blocked — see PF-3 SSH reachability):
ssh -p 2222 root@15.204.119.241   # or via jumphost once firewall is set
# Type the new password interactively. DO NOT pipe it via stdin (leaves shell history).
passwd root
# New password: <paste contents of ORIGIN_ROOT_EMERGENCY_PWD.secret>
# Retype:       <paste again>

# Immediately lock root SSH login (break-glass only via console from now on):
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
systemctl reload sshd

# Confirm:
grep ^PermitRootLogin /etc/ssh/sshd_config
# Expected: PermitRootLogin no
```

After this step, the OS root password is ONLY usable via the OVH KVM console (IPMI / Rescue mode). Treat it as a break-glass credential.

### Step 2.4 — Run the GitLab installer with the new initial password

```bash
# On workstation:
export GITLAB_ROOT_PASSWORD_INITIAL="$(bash ~/.claude/scripts/fetch-secret.sh GITLAB_ROOT_PASSWORD_INITIAL)"
# Verify non-empty:
[ -n "$GITLAB_ROOT_PASSWORD_INITIAL" ] && echo "OK, password is set (length $(echo -n "$GITLAB_ROOT_PASSWORD_INITIAL" | wc -c))"

cd helix-stax-infrastructure
ansible-playbook playbooks/install-gitlab.yml -e target_hosts=prod_origin

# The | mandatory filter will abort if the env var is empty.
```

### Step 2.5 — Post-install: create admin, block root, delete initial password

Within 1 hour of a successful install:

```bash
# 1. Web UI: https://platform.helixstax.net
#    Login as: root / <GITLAB_ROOT_PASSWORD_INITIAL>
#    Create a new user: wakeem-admin (Admin role)
#    Enable MFA (TOTP) for wakeem-admin
#    Create a personal access token (api, read_repository, write_repository)
#    Store the PAT as GITLAB_WAKEEM_ADMIN_PAT in Cloudflare Secrets Store

# 2. Via gitlab-rails runner (on the origin host):
ssh wakeem-admin@15.204.119.241 -p 2222
sudo gitlab-rails runner "
  root_user = User.find_by_username('root')
  root_user.block!
  puts 'root blocked: ' + root_user.state
"
# Expected output: root blocked: blocked

# 3. Delete the initial password from Cloudflare Secrets Store:
wrangler secrets-store secret delete \
  --store-id 76b8b700e1a544659920dc3a843f9626 \
  --name GITLAB_ROOT_PASSWORD_INITIAL

# 4. Redeploy the worker (the binding still exists in wrangler.jsonc — harmless;
#    resolveSecretValue returns null, get_secret returns an error. But for
#    hygiene, remove the binding in a follow-up commit):
#    File: shared/cloudflare-workers/secrets-vault/wrangler.jsonc
#    Remove the GITLAB_ROOT_PASSWORD_INITIAL binding entry.
#    File: shared/cloudflare-workers/secrets-vault/src/index.ts
#    Remove 'GITLAB_ROOT_PASSWORD_INITIAL' from ALLOWED_SECRETS set.
#    File: shared/cloudflare-workers/secrets-vault/worker-configuration.d.ts
#    Remove the GITLAB_ROOT_PASSWORD_INITIAL property.
#    Commit: "chore(secrets-vault): remove GITLAB_ROOT_PASSWORD_INITIAL (root blocked)"
#    wrangler deploy
```

---

## Section 3 — History rewrite (ONLY if the password is found in git history later)

**DO NOT RUN unless Section 1's history check returned non-empty output.**

### Section 3.1 — Pre-flight

```bash
# 1. Announce merge freeze to all contributors (even if it is only you).
#    All in-flight branches must be pushed and backed up before rewrite.

# 2. Clone a fresh mirror (do NOT use your working clone — rewrite is destructive):
cd /tmp
git clone --mirror git@github.com:KeemWilliams/helix-stax-infrastructure.git
cd helix-stax-infrastructure.git

# 3. Install git-filter-repo (do NOT use git filter-branch — it is obsolete
#    and has known corruption bugs):
pip install --user git-filter-repo
# or: brew install git-filter-repo

# 4. Record the current HEAD of every branch for audit:
git for-each-ref --format='%(refname:short) %(objectname)' refs/heads/ > /tmp/pre-rewrite-refs.txt
```

### Section 3.2 — Rewrite

```bash
# Create the replacement expression file. Put EACH leaked literal on its own line.
# IMPORTANT: do NOT paste this content into the repo or this runbook.
# The placeholder tokens below MUST be replaced with the actual literal values,
# sourced from the PF-1 security handoff / incident ticket / out-of-band notes.
# Then write this file to /tmp and delete immediately after filter-repo completes.
cat > /tmp/leaked-secrets.txt <<'EOF'
<PASTE_ACTUAL_32CHAR_HEX_HERE>==>REDACTED_GITLAB_ROOT_PW
<PASTE_ACTUAL_12CHAR_OS_PW_HERE>==>REDACTED_OS_ROOT_PW
EOF
chmod 600 /tmp/leaked-secrets.txt

# Run the rewrite (in the mirror clone):
git filter-repo --replace-text /tmp/leaked-secrets.txt --force

# Verify the secrets are gone from all history (substitute the actual literals;
# do NOT paste them into any committed file — use `read -s` for interactive input):
read -rs -p "Leaked GitLab literal: " OLD_GL && echo
read -rs -p "Leaked OS literal:     " OLD_OS && echo
git log --all -p -S "$OLD_GL" | head
git log --all -p -S "$OLD_OS" | head
unset OLD_GL OLD_OS
# Both MUST return empty output. If either is non-empty, the rewrite failed —
# do NOT force-push; escalate to security-engineer.
rm -f /tmp/leaked-secrets.txt
```

### Section 3.3 — Force-push and notify

```bash
# USER CONFIRMATION GATE — do NOT run without explicit approval.
# Force-push overwrites the remote. Every contributor will need to re-clone or
# hard-reset their local branches; PRs based on rewritten commits will be
# invalidated and need to be rebased.
git push --force --mirror

# Open GitHub → Settings → Branches → cache invalidation
# If you had GitHub Actions caches or Dependabot PRs, they will need to be
# regenerated.
```

### Section 3.4 — Contributor notification template

Send the following via Rocket.Chat + email (Rocket.Chat DM for urgency, email for audit trail):

```
Subject: [URGENT] helix-stax-infrastructure history rewritten — action required

At <UTC timestamp> we rewrote the git history of
KeemWilliams/helix-stax-infrastructure to remove a leaked credential.

Action required by every contributor BEFORE next push:

  1. Back up any un-pushed work on any branch:
     git stash -u                         # on each affected branch
     git branch backup/<name>-prerewrite  # for each branch with commits not yet on remote

  2. Re-clone or hard-reset:
     git fetch origin
     git reset --hard origin/<your-branch>
     # Open PRs must be rebased on the new history.

  3. Purge local reflog (optional — eliminates the old commits from your local
     clone so they cannot accidentally be pushed back):
     git reflog expire --expire=now --all
     git gc --prune=now --aggressive

If you have any local branches older than <UTC timestamp> that contain
commits NOT on the remote, contact Wakeem BEFORE pushing.

The removed credential is already rotated — if you still have a copy of the
old value, shred it.
```

### Section 3.5 — Post-rewrite hardening

```bash
# 1. GitHub → Settings → Secrets and variables → Actions → rotate any workflow
#    secret that referenced files in the rewritten blob trees.

# 2. Invalidate all outstanding deploy keys if any were committed with the
#    credential by accident.

# 3. Update docs/runbooks/credential-rotation-checklist.md with a new row
#    for this rotation + timestamp + SHA ranges affected.
```

---

## Section 4 — Rollback plan

If the rotation makes the GitLab instance unreachable:

1. **OS root access**: via OVH web console → KVM → log in with the new
   `ORIGIN_ROOT_EMERGENCY_PWD`. Reset `PermitRootLogin yes` only if strictly
   needed, and re-disable within the same session.
2. **GitLab**: if the password in the secrets-vault does not match what the
   GitLab server was initialized with (e.g. partial install), re-run:
   ```bash
   sudo gitlab-rails runner "u = User.find_by_username('root'); u.password = ENV['NEW_PW']; u.password_confirmation = ENV['NEW_PW']; u.save!"
   ```
   where `NEW_PW` is the current `GITLAB_ROOT_PASSWORD_INITIAL` value.
3. **Secrets-vault**: the Worker is read-only for secret values; there is no
   "roll back the allowlist" beyond redeploying an older build
   (`wrangler rollback`).

---

## Section 5 — What this runbook does NOT do

- It does not deploy the worker. The PF-6 commits are LOCAL ONLY
  (branch `feat/origin-gitlab-allowlist` in `shared/cloudflare-workers/secrets-vault/`).
  A separate user-approved `wrangler deploy` is required.
- It does not run `git filter-repo` or `git push --force`. Both require
  explicit user authorization and a merge freeze. Section 3 is documentation only.
- It does not upload any secret values. The user must upload each file in
  `.secrets-staging/` to Cloudflare Secrets Store via dashboard or wrangler CLI.
- It does not provision the OVH box. The OS-root rotation steps assume SSH is
  reachable; if SSH is still blocked (per PF-3), use the OVH web console instead.

---

## Section 6 — Items requiring explicit user confirmation

| Step | Action | Confirmation required? |
|---|---|---|
| 2.1 | Upload three `.secret` files to Cloudflare Secrets Store | Yes — destructive to existing vault if names collide |
| 2.2 | `wrangler deploy` for secrets-vault worker | Yes — production Worker endpoint |
| 2.3 | `passwd root` on OVH box | Yes — locks out current SSH session if typo'd |
| 2.3 | `PermitRootLogin no` in sshd_config | Yes — if `wakeem-admin` OS account not yet created, this locks the box |
| 2.4 | `ansible-playbook install-gitlab.yml` | Yes — 5-10 min install, irreversible without package remove |
| 2.5 | `gitlab-rails runner "root_user.block!"` | Yes — loses root web access until unblock |
| 2.5 | `wrangler secrets-store secret delete GITLAB_ROOT_PASSWORD_INITIAL` | Yes — after confirming wakeem-admin + MFA works |
| 3.2 | `git filter-repo --replace-text` on mirror | Yes — only if Section 1 history check is non-empty |
| 3.3 | `git push --force --mirror` | Yes — invalidates every outstanding PR |

Steps without a "Yes" confirmation cell are safe to run unattended. Every step above requires user go-ahead.

---

## Section 7 — Items safe to automate (no user gate)

- Regeneration of staging secret files via `openssl rand` (already done during
  PF-1 prep; files in `.secrets-staging/` with `0600` perms).
- Static verification of the worker (`tsc --noEmit`, `git diff` review).
- Grep-based scanning for the leaked literal across the repo (Section 1).
- Writing this runbook and other pure-documentation artefacts.

---

## Change log

| Date | Author | Change |
|---|---|---|
| 2026-04-19 | security-engineer (PACT) | Initial draft; PF-1 prep complete, no destructive actions taken |
