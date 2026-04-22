# Recovery: OpenTofu State Corrupted

**Scenario**: The OpenTofu state file stored in the R2 backend is corrupted, lost, or out of sync with real infrastructure. `tofu plan` shows everything as a create (state empty), shows impossible drift (state thinks resource gone but it exists), or errors on parse (`state snapshot was created by newer version`).

**Severity**: P1 — Infrastructure continues to run, but IaC is broken. Cannot apply changes safely.

**RTO target**: 2 hours
**RPO target**: 5 minutes (R2 versioning) or last explicit backup

---

## Symptoms

- `tofu plan` reports every resource as `+ create` when they already exist
- `tofu plan` reports resources as `- destroy` when they're clearly still live
- `tofu refresh` returns `Error: Failed to read state`
- `tofu state list` is empty or errors out
- Backend lock won't release: `Error locking state: ConditionalCheckFailedException`

---

## Prerequisites

- R2 access (CF Admin Token with R2 scope, or a dedicated R2 token)
- Backup of last-known-good state file `[NEEDS USER INPUT]: confirm state backup schedule and location`
- OpenTofu version matching what created the state (mismatch = parse errors)
- A recent `tofu plan` / `tofu show` output from when things worked (for comparison)

---

## Diagnosis

1. Fetch current state from R2:
   ```bash
   rclone copy cf-r2:helix-stax-tfstate/infrastructure.tfstate /tmp/state.current
   # or via CF API
   ```
2. Is it valid JSON?
   ```bash
   jq . /tmp/state.current > /dev/null && echo OK || echo CORRUPT
   ```
3. Is it the right schema version?
   ```bash
   jq .version,.terraform_version /tmp/state.current
   ```
4. Check R2 for versioned objects:
   ```bash
   # List all versions of the state file (if bucket versioning enabled)
   # via CF API: /accounts/{id}/r2/buckets/{name}/objects/{key}/versions
   ```
5. Is the backend locked by a dead process?
   ```bash
   # Check for a lock object in R2:
   rclone lsf cf-r2:helix-stax-tfstate/ | grep lock
   ```

---

## Recovery procedure

### Path A — Restore from R2 object version (preferred if versioning enabled)

1. List prior versions of the state file:
   ```bash
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/r2/buckets/helix-stax-tfstate/objects/infrastructure.tfstate/versions" | jq
   ```
2. Download a pre-corruption version:
   ```bash
   # Pick a version ID with a timestamp before the corruption
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/r2/buckets/helix-stax-tfstate/objects/infrastructure.tfstate?versionId=<VER>" \
     -o /tmp/state.good
   ```
3. Validate it:
   ```bash
   jq '.version, .resources | length' /tmp/state.good
   ```
4. Push back as current:
   ```bash
   rclone copy /tmp/state.good cf-r2:helix-stax-tfstate/infrastructure.tfstate
   ```
5. `tofu plan` and compare against expected drift:
   ```bash
   cd opentofu/<module>/
   tofu init
   tofu plan
   ```

### Path B — Restore from explicit state backup

If you have a scheduled backup:
1. Download from B2 or wherever it lives:
   ```bash
   b2 download-file-by-name helix-stax-backups tfstate/latest.tfstate /tmp/state.backup
   ```
2. Upload as current (same as Path A step 4-5).

### Path C — State file is empty, infra is real (adoption)

This happens when the backend itself was wiped. Re-import every resource:

1. Initialize empty state:
   ```bash
   cd opentofu/<module>/
   tofu init
   ```
2. For each resource in the module, run `tofu import`:
   ```bash
   # Example: Hetzner server
   tofu import module.control_plane.hcloud_server.this <SERVER_ID>
   # CF DNS record
   tofu import cloudflare_record.apex <ZONE_ID>/<RECORD_ID>
   # CF Tunnel
   tofu import cloudflare_tunnel.helix_apps <ACCOUNT_ID>/<TUNNEL_ID>
   ```
3. After importing all, run `tofu plan` — expect minor attribute drift; `tofu apply` to reconcile.

### Path D — Stuck lock

1. Identify the lock object in R2 (filename like `.terraform.tfstate.tflock` or similar).
2. If you're certain no tofu process is running anywhere:
   ```bash
   rclone delete cf-r2:helix-stax-tfstate/.terraform.tfstate.tflock
   ```
3. Or use `tofu force-unlock <LOCK_ID>` (the lock ID is in the error message).

---

## Verification

1. `tofu plan` output matches expected state:
   - Zero `+ create` for resources that exist
   - Zero `- destroy` for resources that are live
   - Any drift is legitimate (recent manual changes) and can be applied
2. `tofu state list` returns the expected resource count.
3. `tofu apply` on a minor change (e.g., a tag update) succeeds and persists.

---

## Post-recovery

- **audience::compliance** — Log incident. State corruption is a reliability event for SOC 2.
- Enable (or verify) R2 bucket versioning for the state backend — turns every write into a versioned object.
- Set up automated state backup to B2 on every apply (CI/CD job).
- Consider `tofu state pull > /tmp/state && b2 upload-file ...` as a post-apply hook.
- Review who has write access to the R2 state bucket — reduce blast radius.

---

## Related runbooks

- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — If R2 was wiped via compromise
- [hetzner-account-compromise.md](hetzner-account-compromise.md) — If drift reflects hostile action
