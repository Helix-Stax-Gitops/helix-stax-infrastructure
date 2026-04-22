# GitLab Admin Settings Runbook

**Instance**: platform.helixstax.net (OVH origin 15.204.119.241)
**GitLab CE**: 18.11
**SSH**: `ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241`
**Access**: Cloudflare Tunnel → nginx loopback (127.0.0.1:80)

---

## Root Account

Root is configured as an **API-only service account** (password scrambled 2026-04-21 — no UI login).
All administrative operations are performed via API using the `GITLAB_ROOT_PAT` stored in the CF Secrets Store.

**Fetch the current PAT**:
```bash
JWT=$(cloudflared access token --app=https://secrets-vault.helixstax.workers.dev/)
ROOT_PAT=$(curl -s -H "Cookie: CF_Authorization=${JWT}" \
  https://secrets-vault.helixstax.workers.dev/secret/GITLAB_ROOT_PAT)
```

**Test the PAT**:
```bash
curl -s -H "PRIVATE-TOKEN: ${ROOT_PAT}" http://127.0.0.1/api/v4/user | python3 -m json.tool
```

**PAT scopes**: api, sudo, admin_mode, read_user, read_repository, write_repository, read_registry, write_registry

---

## Root PAT Rotation History

| Date | Old PAT ID | New PAT ID | Expiry | Reason |
|------|-----------|-----------|--------|--------|
| 2026-04-22 | 6 (root-api-only-20260421) | 7 (root-api-20260422-0107) | 2027-04-22 | Transcript leak — PAT value `glpat-vPn3-...` appeared in agent session transcript and was embedded in `.git/config` remote URL of helix-stax-infrastructure repo |

---

## How to Rotate the Root PAT

Use this procedure when the PAT is suspected compromised or as part of a scheduled rotation.

### Prerequisites

- SSH access to OVH origin: `ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241`
- CF Secrets Store access (JWT via `cloudflared access login`)
- Know the current active PAT ID (check vault or query `GET /api/v4/personal_access_tokens`)

### Step 1: Mint New PAT (token written to file, never stdout)

```bash
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 \
  'sudo bash -c "umask 077; sudo gitlab-rails runner '"'"'
NEW_PAT_FILE = \"/tmp/new_gitlab_pat.\" + Process.pid.to_s
u = User.find(1)
new_pat = PersonalAccessToken.new(
  user: u,
  name: \"root-api-\" + Time.now.strftime(\"%Y%m%d-%H%M\"),
  scopes: [\"api\",\"sudo\",\"admin_mode\",\"read_user\",\"read_repository\",\"write_repository\",\"read_registry\",\"write_registry\"],
  expires_at: 1.year.from_now
)
new_pat.save!
File.open(NEW_PAT_FILE, \"w\") { |f| f.write(new_pat.token) }
File.chmod(0600, NEW_PAT_FILE)
puts \"NEW_PAT_ID=\" + new_pat.id.to_s
puts \"NEW_PAT_NAME=\" + new_pat.name
puts \"EXPIRES=\" + new_pat.expires_at.to_s
puts \"PAT_FILE=\" + NEW_PAT_FILE
'"'"'"'
```

Note the `NEW_PAT_ID` and `PAT_FILE` path from output.

### Step 2: Read New Token Value

```bash
# Substitute the actual PAT_FILE path from Step 1
sudo cat /tmp/new_gitlab_pat.<PID>
```

### Step 3: Revoke All Prior Active PATs

```bash
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 \
  "sudo gitlab-rails runner '
new_id = <NEW_PAT_ID_FROM_STEP_1>
u = User.find(1)
u.personal_access_tokens.active.where.not(id: new_id).each do |t|
  puts \"Revoking id=#{t.id} name=#{t.name}\"
  t.revoke!
end
'"
```

### Step 4: Update CF Secrets Store

Get the secret UUID first:
```bash
CF_ACCOUNT_ID=$(curl -s -H "Cookie: CF_Authorization=${JWT}" \
  https://secrets-vault.helixstax.workers.dev/secret/CLOUDFLARE_ACCOUNT_ID)
WORKERS_TOKEN=$(curl -s -H "Cookie: CF_Authorization=${JWT}" \
  https://secrets-vault.helixstax.workers.dev/secret/CLOUDFLARE_TOKEN_WORKERS)

# List to find UUID
curl -s "https://api.cloudflare.com/client/v4/accounts/${CF_ACCOUNT_ID}/secrets_store/stores/76b8b700e1a544659920dc3a843f9626/secrets?per_page=100" \
  -H "Authorization: Bearer ${WORKERS_TOKEN}" | python3 -c "
import sys,json
for s in json.load(sys.stdin).get('result',[]):
    if 'GITLAB' in s.get('name',''):
        print(s['name'], s['id'])
"
```

Update the value:
```bash
GITLAB_SECRET_UUID="<UUID from above>"
NEW_PAT_VALUE=$(sudo cat /tmp/new_gitlab_pat.<PID>)

curl -s -X PATCH \
  "https://api.cloudflare.com/client/v4/accounts/${CF_ACCOUNT_ID}/secrets_store/stores/76b8b700e1a544659920dc3a843f9626/secrets/${GITLAB_SECRET_UUID}" \
  -H "Authorization: Bearer ${WORKERS_TOKEN}" \
  -H "Content-Type: application/json" \
  -d "{\"value\": \"${NEW_PAT_VALUE}\", \"scopes\": [\"workers\"]}"
```

### Step 5: Shred Temp File on Origin

```bash
ssh -i ~/.ssh/origin_key -p 2222 wakeem@15.204.119.241 \
  "sudo shred -u /tmp/new_gitlab_pat.<PID>"
```

### Step 6: Scrub Local .git/config Files

Check all local repos for embedded credentials:
```bash
find ~/HelixStax -name "config" -path "*/.git/config" -exec grep -l "glpat" {} \;
```

For any repo containing an embedded PAT in a remote URL:
```bash
git -C <repo-path> remote set-url origin https://platform.helixstax.net/platform/infrastructure/main.git
```

### Step 7: Verify

```bash
# Old PAT should return 401
OLD_PAT="<revoked-value>"
ssh wakeem@15.204.119.241 -p 2222 -i ~/.ssh/origin_key \
  "curl -s -o /dev/null -w '%{http_code}' -H 'PRIVATE-TOKEN: ${OLD_PAT}' http://127.0.0.1/api/v4/user"
# Expected: 401

# New PAT should return 200
NEW_PAT=$(curl -s -H "Cookie: CF_Authorization=${JWT}" \
  https://secrets-vault.helixstax.workers.dev/secret/GITLAB_ROOT_PAT)
ssh wakeem@15.204.119.241 -p 2222 -i ~/.ssh/origin_key \
  "curl -s -o /dev/null -w '%{http_code}' -H 'PRIVATE-TOKEN: ${NEW_PAT}' http://127.0.0.1/api/v4/user"
# Expected: 200
```

### Step 8: Document in Rotation History Table (this file)

Add a row to the rotation history table above.

---

## Bundle-Loopback Push (Pushing to platform.helixstax.net)

Since the GitLab instance is behind a Cloudflare Tunnel (no direct external git push), pushing from a workstation requires a bundle-loopback:

```bash
# 1. Create bundle on workstation
git bundle create /tmp/infra-bundle.bundle HEAD main chore/rotate-gitlab-root-pat

# 2. Copy to origin
scp -P 2222 -i ~/.ssh/origin_key /tmp/infra-bundle.bundle wakeem@15.204.119.241:/tmp/

# 3. Push from origin via loopback
PAT=$(curl -s -H "Cookie: CF_Authorization=${JWT}" \
  https://secrets-vault.helixstax.workers.dev/secret/GITLAB_ROOT_PAT)

ssh -p 2222 -i ~/.ssh/origin_key wakeem@15.204.119.241 \
  "git clone /tmp/infra-bundle.bundle /tmp/infra-clone && \
   cd /tmp/infra-clone && \
   git remote set-url origin https://oauth2:${PAT}@127.0.0.1/platform/infrastructure/main.git && \
   git push origin chore/rotate-gitlab-root-pat && \
   cd / && rm -rf /tmp/infra-clone /tmp/infra-bundle.bundle"
```

---

## GitLab CE 18.x Breaking Changes

Keys removed in GitLab 18.0 (do NOT add to gitlab.rb):
- `grafana['enable']` — Grafana bundling removed
- `git_data_dirs` — Use `gitaly['configuration']` instead
- `puma['tcp_address'] = nil` — Use `puma['listen'] = ''` to disable TCP bind

See `docs/runbooks/infra/` and memory file `feedback_gitlab18_removed_keys.md` for full list.

---

## Common Admin Operations

### List All Users

```bash
PAT=$(curl -s -H "Cookie: CF_Authorization=${JWT}" \
  https://secrets-vault.helixstax.workers.dev/secret/GITLAB_ROOT_PAT)
ssh -p 2222 -i ~/.ssh/origin_key wakeem@15.204.119.241 \
  "curl -s -H 'PRIVATE-TOKEN: ${PAT}' http://127.0.0.1/api/v4/users | python3 -m json.tool"
```

### Create Project

```bash
curl -s -X POST http://127.0.0.1/api/v4/projects \
  -H "PRIVATE-TOKEN: ${PAT}" \
  -H "Content-Type: application/json" \
  -d '{"name": "my-project", "namespace_id": 1, "visibility": "private"}'
```

### Check Instance Health

```bash
ssh -p 2222 -i ~/.ssh/origin_key wakeem@15.204.119.241 \
  "curl -s http://127.0.0.1/-/health"
# Expected: "GitLab OK"
```
