# Recovery: All Git History Corrupted

**Scenario**: Git repos on the GitLab origin return corruption errors — `object file empty`, `bad object`, `pack file corrupt`, `fatal: loose object X is corrupt`. Usually caused by disk I/O failures, filesystem bugs, or incomplete writes during a crash. Specific commits, blobs, or packfiles are unreadable.

**Severity**: P1 if isolated; P0 if multiple repos affected.

**RTO target**: 1 hour per repo
**RPO target**: 0 (git is distributed — full history exists in local clones)

---

## Symptoms

- `git pull` returns `error: object file .git/objects/XX/YYY is empty`
- `git fsck` returns `missing blob` or `broken link from`
- GitLab UI: repo page shows "internal error" or 500
- GitLab background-jobs logs: `Gitlab::Git::CommandError`

---

## Prerequisites

- SSH / sudo on GitLab VPS
- Team members with local clones of affected repos
- restic backup access (`b2:helix-stax-backups:gitlab`)
- `GITLAB_ROOT_PAT`

---

## Diagnosis

1. Identify corrupted repos:
   ```bash
   ssh ubuntu@15.204.119.241 <<'EOF'
   sudo find /var/opt/gitlab/git-data/repositories/@hashed/ -name "*.git" -type d \
     | while read repo; do
       if ! sudo -u git git -C "$repo" fsck --no-reflogs --full 2>/dev/null; then
         echo "CORRUPT: $repo"
       fi
     done
   EOF
   ```
2. For each corrupt repo, identify which objects are bad:
   ```bash
   ssh ubuntu@15.204.119.241 "sudo -u git git -C /var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git fsck --no-reflogs --full 2>&1" | head -20
   ```
3. Check disk health — corruption often indicates failing hardware:
   ```bash
   ssh ubuntu@15.204.119.241 "sudo dmesg -T | grep -iE 'error|fail' | tail -20"
   ssh ubuntu@15.204.119.241 "sudo smartctl -a /dev/sda | head -40"
   ```

---

## Recovery procedure

### Path A — Recover from local clone (fastest)

If a team member has a clone with full history:

1. Confirm local clone has the missing objects:
   ```bash
   cd /path/to/local/clone
   git fsck --full
   git log --all --oneline | wc -l  # compare to GitLab count if known
   ```
2. Push the clone's full history to the corrupt remote:
   ```bash
   git push --mirror origin
   # --mirror pushes every ref including branches, tags, and notes
   ```
3. GitLab will rewrite its objects from the pushed packs. This may fail if GitLab's indexes are corrupt — if so, continue to Path B.

### Path B — Repair in place with git plumbing

1. SSH to GitLab VPS.
2. For each corrupt repo, attempt repack from scratch:
   ```bash
   ssh ubuntu@15.204.119.241 <<'EOF'
   cd /var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git
   sudo -u git git fsck --full --no-reflogs 2>&1 | tee /tmp/fsck-report
   # If missing objects can be recovered from a local copy:
   sudo -u git git unpack-objects < /tmp/recovered-pack.pack
   sudo -u git git repack -a -d -f
   sudo -u git git gc --prune=now
   EOF
   ```
3. If corrupt objects remain: Path C.

### Path C — Restore from restic backup

1. Download the most recent repo-specific backup:
   ```bash
   ssh ubuntu@15.204.119.241 <<'EOF'
   sudo restic -r b2:helix-stax-backups:gitlab snapshots --last
   sudo restic -r b2:helix-stax-backups:gitlab restore <SNAPSHOT_ID> \
     --target /tmp/restore \
     --include "/var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git"
   EOF
   ```
2. Stop GitLab, swap the repo, restart:
   ```bash
   ssh ubuntu@15.204.119.241 <<'EOF'
   sudo gitlab-ctl stop
   sudo mv /var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git /var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git.broken
   sudo cp -r /tmp/restore/var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git /var/opt/gitlab/git-data/repositories/@hashed/xx/yy/
   sudo chown -R git:git /var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git
   sudo gitlab-ctl start
   sudo gitlab-rake gitlab:git:fsck
   EOF
   ```
3. Push any missing commits from local clones that are newer than the backup:
   ```bash
   cd /path/to/local/clone
   git push origin HEAD:main
   git push --tags origin
   ```

### Path D — Hardware failure suspected

If `smartctl` shows SSD wear-out, `dmesg` shows block-level errors, or multiple repos are corrupt across disk regions:

1. Follow [gitlab-origin-vps-dies.md](gitlab-origin-vps-dies.md) — rebuild on new hardware.
2. Don't try to salvage data on a failing disk beyond the minimum needed.

---

## Verification

1. All repos pass fsck:
   ```bash
   ssh ubuntu@15.204.119.241 "sudo gitlab-rake gitlab:git:fsck"
   ```
2. Clone from workstation succeeds:
   ```bash
   git clone https://platform.helixstax.net/<group>/<repo>.git /tmp/v
   cd /tmp/v && git fsck
   ```
3. Commit counts match expected.
4. ArgoCD sync succeeds.

---

## Post-recovery

- **audience::compliance** — Log corruption events — pattern matters for SOC 2 (infrastructure reliability control).
- Run `smartctl` on the disk weekly; set up Grafana alert for SMART attribute degradation.
- If corruption recurs, migrate to a different host / disk / provider.
- Ensure restic backups include `.git` object integrity (restic verifies its own backup integrity via `restic check`).

---

## Related runbooks

- [gitlab-origin-vps-dies.md](gitlab-origin-vps-dies.md) — If hardware is failing
- [gitlab-projects-deleted.md](gitlab-projects-deleted.md) — If project is gone, not corrupt
- [origin-restore-drill.md](../origin-restore-drill.md) — Restore procedure reference
