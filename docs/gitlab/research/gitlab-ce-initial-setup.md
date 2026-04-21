# GitLab CE 18.10.1 — Initial Setup Reference

**Instance**: platform.helixstax.net
**Edition**: Community Edition 18.10.1
**Audience**: Single-operator consulting firm
**Sources**: docs.gitlab.com (verified March 2026)

---

## 1. Disable Public Sign-Up

**Where**: Admin > Settings > General > New user account restrictions

| Setting | Value |
|---------|-------|
| Allow new user accounts | **Uncheck** (disables all public registration) |
| Require admin approval for new sign-ups | Enable as belt-and-suspenders if you want the form to remain visible but gated |

For a single-operator firm, uncheck "Allow new user accounts" entirely. There is no reason for the registration form to exist.

**Alternative via Rails console** (if you need to lock it programmatically):
```ruby
ApplicationSetting.first.update(signup_enabled: false)
```

---

## 2. Sign-In Restrictions

**Where**: Admin > Settings > General > Sign-in restrictions

### Two-Factor Authentication

| Setting | Value |
|---------|-------|
| Enforce two-factor authentication | **Enable** |
| Grace period | 0 days (you are the only user — enforce immediately) |
| Enforce 2FA for administrators | **Enable** |
| Enable Admin Mode | **Enable** — forces re-authentication before admin actions |

### Password Authentication

| Setting | Value |
|---------|-------|
| Allow password authentication for web interface | Enable (keep — you need it for initial login before SSO) |
| Allow password authentication for Git over HTTPS | Enable (needed for local tooling; disable later if using SSH-only) |

### Session Timeout

**Where**: Admin > Settings > General > Account and limit

| Setting | Value |
|---------|-------|
| Session duration (minutes) | **1440** (24 hours — reasonable for solo use; drop to 480 for compliance) |
| Expire session from creation date | Disable (forces re-login even if active — disruptive for solo use) |
| Remember me | Disable (keeps session durations predictable) |

### Password Complexity

**Where**: Admin > Settings > General > New user account restrictions

| Setting | Value |
|---------|-------|
| Minimum password length | **12** |
| Require number | Enable |
| Require uppercase letter | Enable |
| Require lowercase letter | Enable |
| Require symbol | Optional (enable for stricter posture) |

### Email Notification for Unknown Sign-Ins

| Setting | Value |
|---------|-------|
| Email notification for unknown sign-ins | **Enable** — alerts you if someone signs in from an unfamiliar IP |

---

## 3. Visibility Defaults

**Where**: Admin > Settings > General > Visibility and access controls

| Setting | Value | Reason |
|---------|-------|--------|
| Default project visibility | **Private** | Consulting code is not public |
| Default snippet visibility | **Private** | Snippets often contain config/credential fragments |
| Default group visibility | **Private** | No reason for groups to be public |
| Restrict visibility levels | Remove "Public" from allowed levels | Prevents accidental public projects |
| Allow users to create top-level groups | **Disable** | You are the only user; no need |

**Git access protocol**: Set to "Both SSH and HTTP" initially, then restrict to SSH-only after confirming all workflows use SSH.

---

## 4. Account and Repository Limits

**Where**: Admin > Settings > General > Account and limit

| Setting | Recommended Value | Default | Notes |
|---------|-------------------|---------|-------|
| Maximum attachment size (MiB) | **25** | 100 | Reduces storage consumption; 25 MB covers most diagrams and screenshots |
| Maximum push size (MiB) | **50** | None | Prevents accidental large file pushes |
| Default projects limit per user | **100** | 100 | Fine for single user |
| Maximum export size (MiB) | **500** | 0 (unlimited) | Cap export sizes |
| Maximum import size (MiB) | **50** | 50 | Keep at default |
| Personal access token max lifetime | **365** days | 365 | Enforce rotation annually; reduce to 90 for stricter posture |
| SSH key max lifetime | **365** days | None | Set a limit to enforce rotation |

**Note**: Repository size limit (per-project cap) requires Premium/Ultimate. It is not available in CE. Manage this via storage quotas at the OS/filesystem level instead.

---

## 5. CI/CD Defaults

**Where**: Admin > Settings > CI/CD > Continuous Integration and Deployment

| Setting | Recommended Value | Default | Notes |
|---------|-------------------|---------|-------|
| Default to Auto DevOps for all projects | **Disable** | Disabled | Keep off; Auto DevOps is noisy and opinionated |
| Maximum artifacts size (MiB) | **100** | 100 | Fine; increase per-project if needed |
| Default artifacts expiration | **30 days** | 30 days | Reasonable; artifacts auto-delete after 30 days |
| Keep artifacts from most recent successful pipeline | **Enable** | Enabled | Prevents last-known-good artifacts from expiring |
| Archive pipelines after (days) | **90** | None | Set to 90 so old pipelines become read-only and are excluded from retention queries |
| Maximum includes per pipeline | 150 | 150 | Fine for small team |
| Shared runners enabled for new projects | **Disable** | Disabled | You control which projects get runners explicitly |
| Default CI/CD configuration file | `.gitlab-ci.yml` | `.gitlab-ci.yml` | Leave at default |

**Where**: Admin > Settings > CI/CD > Job logs

| Setting | Value |
|---------|-------|
| Incremental logging | Disable (requires object storage; add only if you configure MinIO/S3) |

---

## 6. Container Registry Cleanup

GitLab CE includes the container registry. Cleanup operates at two levels.

### Per-Project Cleanup Policy

**Where**: Project > Settings > Packages and registries > Cleanup policy

Set a default policy via Rails console to apply to all projects:
```ruby
# Run in: Admin > Monitoring > Rails console (or `gitlab-rails console` on host)
Project.all.each do |p|
  p.container_expiration_policy.update!(
    enabled: true,
    cadence: '1d',          # run daily
    keep_n: 10,             # keep 10 most recent tagged images
    older_than: '90d',      # delete tags older than 90 days
    name_regex_delete: '.*', # apply to all tags
    name_regex_keep: 'latest|main|release-.*' # never delete these
  )
end
```

### Garbage Collection (Instance-Level)

Orphaned layers accumulate and consume disk. Schedule weekly GC.

Create `/etc/cron.d/gitlab-registry-gc`:
```
0 3 * * 0  root gitlab-ctl registry-garbage-collect -m
```

The `-m` flag removes both unreferenced layers and untagged manifests.

**Zero-downtime GC** (if registry is active): Enable read-only mode in `/etc/gitlab/gitlab.rb` before running, then disable after:
```ruby
registry['storage'] = {
  'filesystem' => { 'rootdirectory' => '/var/opt/gitlab/gitlab-rails/shared/registry' },
  'maintenance' => { 'readonly' => { 'enabled' => true } }
}
```

### Registry Token Duration

**Where**: Admin > Settings > CI/CD > Container Registry

| Setting | Value |
|---------|-------|
| Authorization token duration (minutes) | **5** | Reduce from default to minimize token exposure window |

---

## 7. Security Settings

### Rate Limiting

**Where**: Admin > Settings > Network > Protected paths

GitLab applies rate limiting to authentication endpoints by default (10 req/min per IP, 60-second lockout). Keep defaults. The protected paths include sign-in, sign-up, and password reset.

**Where**: Admin > Settings > Network > Throttling

| Throttle Type | Enable | Notes |
|---------------|--------|-------|
| Unauthenticated API requests | **Enable** | Default 10 req/sec |
| Authenticated API requests | **Enable** | Default 40 req/sec |
| Unauthenticated web requests | **Enable** | Protects public pages |
| Authenticated web requests | **Enable** | |

### SSH Key Restrictions

**Where**: Admin > Settings > General > Visibility and access controls > SSH key settings

| Setting | Value |
|---------|-------|
| RSA minimum key length | **3072** bits (or require 4096) |
| DSA keys | **Forbidden** |
| ECDSA keys | Allow (256+) |
| ED25519 | Allow (preferred) |
| RSA-SHA2 | Allow |

### Personal Access Token Restrictions

**Where**: Admin > Settings > General > Account and limit

| Setting | Value |
|---------|-------|
| Maximum PAT lifetime | **365** days (reduce to 90 for tighter rotation) |
| Token prefix | Leave as `glpat-` (makes tokens identifiable in logs) |

### Outbound Request Restrictions

**Where**: Admin > Settings > Network > Outbound requests

| Setting | Value | Notes |
|---------|-------|-------|
| Allow requests to the local network from webhooks and integrations | **Disable** | Prevents SSRF attacks via webhooks |
| Allow requests to the local network from system hooks | **Disable** | Same reason |

### Instance-Level Variables Security

**Where**: Admin > Settings > CI/CD > Variables

- Do not store secrets as unmasked instance-level CI/CD variables. Use project-level masked/protected variables scoped to protected branches only.

### Dependency Scanning / Security Features

GitLab CE does not include SAST, DAST, or dependency scanning (those are Ultimate). For CE:
- Use `.gitlab-ci.yml` with `trivy` or `grype` in your pipelines manually.
- CrowdSec on the host provides brute-force protection at the network layer.

---

## 8. Appearance and Branding

**Where**: Admin > Settings > Appearance

| Element | Setting | Value for Helix Stax |
|---------|---------|----------------------|
| Logo (nav header) | Upload PNG/SVG under 1 MB, optimal 24px height | Use Helix Stax logo from helixstax.com repo |
| Favicon | Upload 32×32 PNG or ICO | Use HS favicon |
| Sign-in page title | Text field | `Helix Stax Platform` |
| Sign-in page description | Markdown | `Internal platform. Authorized access only.` |
| Sign-in page logo | Upload PNG under 1 MB, 128px height | Use Helix Stax logo |
| System header/footer | Optional text | Add `INTERNAL — AUTHORIZED USERS ONLY` as header if you want a compliance banner |
| PWA display name | Text | `Helix Stax GitLab` |
| PWA short name | Text | `Stax Git` |

**Default navigation theme** (applies to all users): Edit `/etc/gitlab/gitlab.rb`:
```ruby
gitlab_rails['navigation_theme'] = 'indigo'  # or 'dark', 'blue', 'green'
```
Run `gitlab-ctl reconfigure` after.

---

## 9. Recommended Group and Project Structure

For a solo consulting firm, keep the structure shallow.

```
platform.helixstax.net/
├── helix-stax/                        (group — internal platform work)
│   ├── infrastructure                 (project — Helm, Ansible, OpenTofu)
│   ├── runbooks                       (project — operational documentation)
│   └── agents                        (project — agent configs and skills)
│
├── clients/                           (group — one subgroup per client)
│   ├── client-a/                      (subgroup)
│   │   ├── deliverables               (project — reports, assessments)
│   │   └── automation                 (project — n8n workflows, scripts)
│   └── client-b/                      (subgroup)
│
└── shared/                            (group — reusable assets)
    ├── ctga-framework                 (project — CTGA scoring engine)
    ├── templates                      (project — GitLab CI templates)
    └── toolbox                        (project — shared scripts/utilities)
```

**Group settings to apply to all groups**:
- Visibility: Private
- Two-factor requirement: Required (enforces 2FA at group level as a backstop)
- Project creation: Owner only
- Subgroup creation: Owner only

**Protected branch defaults** (set as project-level defaults or via `.gitlab-ci.yml` defaults):
- `main` — no direct push, require merge request, require approval from 1 reviewer (yourself as fallback)
- `release-*` — same rules

---

## 10. Runner Setup Basics

### Runner Scope Decision

For a single-operator instance, use **instance runners** (shared across all projects). You do not need group or project runners unless a project has unusual executor requirements.

### Registration Steps (GitLab 18.x — Token-Based)

1. Go to **Admin > CI/CD > Runners > New instance runner**
2. Set tags (e.g., `docker`, `linux`, `helix`)
3. Copy the authentication token (shown once)
4. On the runner host (can be the GitLab host itself for small setups, or a dedicated node):

```bash
# Install gitlab-runner
curl -L https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.rpm.sh | sudo bash
sudo dnf install gitlab-runner

# Register the runner
sudo gitlab-runner register \
  --non-interactive \
  --url "https://platform.helixstax.net" \
  --token "<your-token>" \
  --executor "docker" \
  --docker-image "alpine:latest" \
  --description "helix-stax-runner-01"
```

5. Verify: **Admin > CI/CD > Runners** — runner should appear as Online.

### Key Runner Config Settings

Edit `/etc/gitlab-runner/config.toml` after registration:

```toml
concurrent = 4             # max simultaneous jobs; set to CPU count - 1

[[runners]]
  name = "helix-stax-runner-01"
  url = "https://platform.helixstax.net"
  executor = "docker"
  [runners.docker]
    image = "alpine:latest"
    volumes = ["/cache"]
    privileged = false      # keep false; set true only if building Docker images in CI
    disable_cache = false
    shm_size = 0
```

### Runner Security Notes

- Do not run runners as `root`. The `gitlab-runner` service user is created during install.
- If you need Docker image builds in CI (Docker-in-Docker), use Kaniko or Buildah instead of `privileged = true`.
- Assign the runner to protected branches only via: Admin > CI/CD > Runners > Edit runner > Check "Run untagged jobs" only for trusted pipelines.

---

## Post-Setup Checklist

After completing all settings above, verify:

- [ ] Sign-up disabled — confirm by opening a private browser window and visiting the instance URL (no registration link visible)
- [ ] 2FA enforced — sign out and back in; 2FA setup should be required
- [ ] Admin Mode active — go to Admin area; should prompt for re-authentication
- [ ] SMTP working — Admin > Settings > General > Email > Send test email
- [ ] Runner online — Admin > CI/CD > Runners shows green status
- [ ] Container registry accessible — `docker login platform.helixstax.net`
- [ ] Backup configured — `/etc/cron.d/gitlab-backup` running daily (`gitlab-backup create`)
- [ ] Visibility spot-check — create a test project, confirm it defaults to Private

---

## SMTP Quick Config (gitlab.rb)

For Google Workspace (admin@helixstax.com):
```ruby
gitlab_rails['smtp_enable'] = true
gitlab_rails['smtp_address'] = "smtp.gmail.com"
gitlab_rails['smtp_port'] = 587
gitlab_rails['smtp_user_name'] = "admin@helixstax.com"
gitlab_rails['smtp_password'] = "<app-password>"
gitlab_rails['smtp_domain'] = "helixstax.com"
gitlab_rails['smtp_authentication'] = "login"
gitlab_rails['smtp_enable_starttls_auto'] = true
gitlab_rails['smtp_tls'] = false
gitlab_rails['smtp_openssl_verify_mode'] = 'peer'
gitlab_rails['gitlab_email_from'] = 'gitlab@helixstax.com'
gitlab_rails['gitlab_email_reply_to'] = 'noreply@helixstax.com'
```

Run `sudo gitlab-ctl reconfigure` after any `gitlab.rb` change.

---

*Sources: docs.gitlab.com/administration/settings/ — verified March 2026 against GitLab CE 18.10.1*
