# GitLab CE Admin Settings Runbook

**Instance**: OVH origin — 15.204.119.241  
**SSH**: `ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241`  
**GitLab version**: CE 18.11  
**Access**: https://platform.helixstax.net (via Cloudflare Tunnel 9ddb756e)

---

## Root Account: API-Only (Service Account)

**State as of 2026-04-21**: Root is a locked-down service account. UI login is intentionally
impossible — the password has been scrambled to a random 64-char hex value. The account
exists solely for emergency admin operations via API.

### Emergency Credential

The root Personal Access Token is stored in the secrets vault:

```bash
bash ~/.claude/scripts/fetch-secret.sh GITLAB_ROOT_PAT
```

| Field | Value |
|-------|-------|
| PAT name | `root-api-only-20260421` |
| PAT id | 6 |
| Scopes | `api`, `sudo`, `admin_mode`, `read_user`, `read_repository`, `write_repository`, `read_registry`, `write_registry` |
| Expires | **2027-04-21** — rotate before this date |
| Vault key | `GITLAB_ROOT_PAT` |

**Expiry reminder**: Add a calendar reminder for 2027-04-14 (one week before expiry) to rotate.

### What "API-only" means

- Root cannot log in via the GitLab web UI (password is `SecureRandom.hex(32)` — unknown and unsaved)
- Root has no 2FA to worry about — PATs bypass 2FA enforcement
- Root has accepted the instance ToS programmatically (`accepted_term_id = 1`)
- Root has 0 SSH keys registered
- Root has 0 active web sessions

### Verify root PAT is working

From the OVH origin via loopback:

```bash
# Fetch PAT from vault first
PAT=$(bash ~/.claude/scripts/fetch-secret.sh GITLAB_ROOT_PAT)

# Verify against loopback API (CF Bot Fight blocks external API calls)
curl -s "http://127.0.0.1/api/v4/user" \
  -H "PRIVATE-TOKEN: $PAT" \
  -H "Host: platform.helixstax.net" | python3 -c "
import sys, json
u = json.load(sys.stdin)
print(f'user={u[\"username\"]} admin={u[\"is_admin\"]} id={u[\"id\"]}')"
```

Expected: `user=root admin=True id=1`

### Rotate the root PAT

When the PAT is expiring or compromised:

```bash
# 1. Mint new PAT via Rails
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 "sudo gitlab-rails runner '
  u = User.find(1)
  # Revoke old PAT(s)
  u.personal_access_tokens.where(revoked: false).each { |p| p.update!(revoked: true) }
  # Mint new
  new_pat = PersonalAccessToken.new(
    user: u,
    name: \"root-api-only-\" + Time.now.strftime(\"%Y%m%d\"),
    scopes: [\"api\",\"sudo\",\"admin_mode\",\"read_user\",\"read_repository\",\"write_repository\",\"read_registry\",\"write_registry\"],
    expires_at: 1.year.from_now
  )
  new_pat.save!
  STDERR.puts new_pat.token
' 2>/tmp/new_root_pat.tmp"

# 2. Push to vault
NEW_PAT=$(ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 "cat /tmp/new_root_pat.tmp")
cd ~/HelixStax/shared/cloudflare-workers/secrets-vault
npx wrangler secrets-store secret list 76b8b700e1a544659920dc3a843f9626 --remote 2>&1 | grep GITLAB_ROOT_PAT
# Note the ID, then delete old and create new:
# npx wrangler secrets-store secret delete 76b8b700e1a544659920dc3a843f9626 --secret-id <ID> --remote
# npx wrangler secrets-store secret create 76b8b700e1a544659920dc3a843f9626 --name GITLAB_ROOT_PAT --value "$NEW_PAT" --comment "Root API-only PAT. Expires <new-date>." --scopes workers --remote
# npx wrangler deploy

# 3. Clean up
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 "rm -f /tmp/new_root_pat.tmp"
```

### Recovery: PAT is compromised or lost

If `GITLAB_ROOT_PAT` is compromised or expired and cannot be rotated via the normal flow,
use Rails console access via SSH as the recovery path:

```bash
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241
sudo gitlab-rails console
```

```ruby
# In the Rails console, mint a new PAT manually
u = User.find(1)
pat = PersonalAccessToken.new(
  user: u,
  name: "root-emergency-#{Time.now.strftime('%Y%m%d%H%M')}",
  scopes: ["api","sudo","admin_mode"],
  expires_at: 7.days.from_now  # Short-lived emergency token
)
pat.save!
puts pat.token  # Copy this value immediately — only shown once
```

Then upload to vault and rotate the compromised token.

---

## MFA Enforcement

### Current State (verified 2026-04-21)

| Setting | Value |
|---------|-------|
| `require_two_factor_authentication` | `true` |
| `two_factor_grace_period` | `48` hours |

### User Compliance Status

| Username | Admin | 2FA Enrolled | Grace Status | Risk |
|----------|-------|-------------|--------------|------|
| Wakeem | yes | yes | compliant | none |
| root | yes | N/A — API-only | no web login possible | none — see above |
| GitLabDuo | no | no | grace not started | low — bot account, PAT-only |

### Root + 2FA: Not Applicable

Root's password is scrambled. No web UI login is possible, so the 2FA grace window cannot
start. The 48h grace clock only starts on a web UI login. Root is immune to 2FA lockout.

### Enabling/Disabling MFA Enforcement

To verify current state:
```bash
sudo gitlab-rails runner '
  s = ApplicationSetting.current
  puts "require_2fa=#{s.require_two_factor_authentication}"
  puts "grace=#{s.two_factor_grace_period}"
  User.where(admin: true).each { |u|
    puts "admin=#{u.username} 2fa=#{u.two_factor_enabled?} grace_from=#{u.otp_grace_period_started_at}"
  }
'
```

To enable (if ever disabled):
```bash
sudo gitlab-rails runner '
  s = ApplicationSetting.current
  s.require_two_factor_authentication = true
  s.two_factor_grace_period = 48
  s.save!
  puts "require_2fa=#{s.require_two_factor_authentication} grace=#{s.two_factor_grace_period}"
'
```

To disable temporarily (e.g. emergency lockout recovery):
```bash
sudo gitlab-rails runner '
  s = ApplicationSetting.current
  s.require_two_factor_authentication = false
  s.save!
  puts "require_2fa=#{s.require_two_factor_authentication}"
'
```

### Emergency: Admin Locked Out by 2FA

If an admin is locked out after grace period expires with no 2FA enrolled:

```bash
# Option 1: Disable 2FA enforcement globally (re-enable after fixing)
sudo gitlab-rails runner '
  s = ApplicationSetting.current
  s.require_two_factor_authentication = false
  s.save!
'
# Log in to UI, enroll 2FA, then re-enable enforcement

# Option 2: Disable 2FA requirement for specific user (resets their grace period)
sudo gitlab-rails runner '
  u = User.find_by(username: "root")
  u.otp_grace_period_started_at = nil
  u.save!
  puts "Grace period reset for #{u.username}"
'
```

---

## Instance ToS (Terms of Service)

Set during Wave A (2026-04-21). Users must accept ToS on first login.

Section 2 of the ToS references MFA as required — this is enforced via the
`require_two_factor_authentication` setting above.

Root's ToS acceptance was set programmatically (2026-04-21) since root cannot use the
web UI. `users.accepted_term_id = 1`, `term_agreements` row id=2.

To check ToS enforcement state:
```bash
sudo gitlab-rails runner '
  s = ApplicationSetting.current
  puts "enforce_terms=#{s.enforce_terms}"
  puts "terms_content_length=#{s.terms.to_s.length} chars"
  User.where(admin: true).each { |u|
    puts "admin=#{u.username} accepted_term_id=#{u.accepted_term_id} required_not_accepted=#{u.required_terms_not_accepted?}"
  }
'
```

---

## GitLabDuo Service Account

`GitLabDuo` is a non-admin bot account used by GitLab Duo AI features. It does not
authenticate via the web UI in normal operation (uses tokens). The 48h grace window
for this account will only start if it attempts a web-based login. Monitor but no
immediate action required.

If GitLabDuo's API token expires and it attempts a web login, it will be prompted
to enroll 2FA. Service accounts should authenticate exclusively via PAT or CI job
tokens, which bypass 2FA enforcement.

---

## Automation and CI/CD Accounts

**2FA enforcement does NOT affect**:
- Personal Access Tokens (PATs)
- CI/CD job tokens
- Deploy tokens
- OAuth application tokens

Any automation (n8n, CI pipelines, Devtron) using PATs will continue to work
after enabling MFA enforcement. Only web UI logins are gated by 2FA.

**Verify a PAT still works post-enforcement**:
```bash
curl --silent --header "PRIVATE-TOKEN: <pat>" \
  https://platform.helixstax.net/api/v4/user | python3 -c "import sys,json; u=json.load(sys.stdin); print(f'auth_ok user={u[\"username\"]}')"
```

---

## Change Log

| Date | Action | Applied By | Notes |
|------|--------|-----------|-------|
| 2026-04-21 | `require_2fa=true`, `grace=48h` | Kit Morrow (devops-engineer) | Verified via Rails runner. Wakeem compliant. root unenrolled — grace not started. |
| 2026-04-21 | Instance ToS applied | Kit Morrow (devops-engineer) | Wave A settings applied. |
| 2026-04-21 | Root converted to API-only service account | Kit Morrow (devops-engineer) | PAT minted (id=6, name=root-api-only-20260421, expires 2027-04-21), password scrambled, sessions revoked (0 active), SSH keys removed (0), ToS accepted programmatically. Vault: GITLAB_ROOT_PAT added, GITLAB_ROOT_PASSWORD_INITIAL removed. |
