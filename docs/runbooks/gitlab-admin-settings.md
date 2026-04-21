# GitLab CE Admin Settings Runbook

**Instance**: OVH origin — 15.204.119.241  
**SSH**: `ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241`  
**GitLab version**: CE 18.11  
**Access**: https://platform.helixstax.net (via Cloudflare Tunnel 9ddb756e)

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
| root | yes | no | grace not started | HIGH — see below |
| GitLabDuo | no | no | grace not started | medium |

### Risk: root Admin Without 2FA

The `root` account has 2FA enforcement ON but has not enrolled 2FA. The 48-hour grace
window starts the moment `root` next logs in via the web UI. If no TOTP is enrolled
before the grace expires, root will be locked out until an admin resets via Rails.

**Recommended action**: Either enroll 2FA on the root account immediately, or convert
it to a service account with no web UI login (use API tokens only).

To enroll 2FA for root:
1. Log in as root at https://platform.helixstax.net
2. Navigate: User Menu > Edit Profile > Account (left sidebar)
3. Expand "Two-Factor Authentication"
4. Scan QR code with TOTP app (Authy, Google Authenticator, etc.)
5. Enter the 6-digit code to confirm
6. Save recovery codes in the secrets vault

To check root's grace window status at any time:
```bash
sudo gitlab-rails runner '
  u = User.find_by(username: "root")
  s = ApplicationSetting.current
  grace_start = u.otp_grace_period_started_at
  puts "2fa_enrolled=#{u.two_factor_enabled?}"
  puts "grace_started=#{grace_start}"
  if grace_start
    expires = grace_start + s.two_factor_grace_period.hours
    puts "grace_expires=#{expires}"
    puts "grace_expired=#{Time.now.utc > expires}"
  else
    puts "grace_not_started=true (clock starts on next web login)"
  end
'
```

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

To check ToS enforcement state:
```bash
sudo gitlab-rails runner '
  s = ApplicationSetting.current
  puts "enforce_terms=#{s.enforce_terms}"
  puts "terms_content_length=#{s.terms.to_s.length} chars"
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
