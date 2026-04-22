# Recovery: GitLab Projects Deleted Accidentally

**Scenario**: One or more GitLab projects have been deleted (accidentally by operator, via automation bug, or by attacker). GitLab CE offers a 7-day soft-delete window for group/project deletion by default. After that, projects are permanently gone and must be restored from backups (git bundles or restic).

**Severity**: P1 if within recovery window; P0 if past 7 days and no backups.

**RTO target**: 30 minutes (within soft-delete window)
**RPO target**: 0 (git is distributed — any local clone has full history)

---

## Symptoms

- `git clone` of a known repo: `fatal: repository 'https://platform.helixstax.net/...' not found`
- GitLab UI: project page returns 404
- ArgoCD: `repository not found` errors
- Admin area → Deleted projects (if within window)

---

## Prerequisites

- `GITLAB_ROOT_PAT` or admin login
- SSH access to GitLab VPS (for filesystem-level recovery)
- Access to any local clones team members have
- restic backup of GitLab (for past-window recovery)

---

## Diagnosis

1. Is the project within the soft-delete window?
   - GitLab Admin Area → **Deleted projects** (top-nav path: Admin → Overview → Projects → "Deleted" tab)
   - Or API: `curl -H "PRIVATE-TOKEN: $PAT" https://platform.helixstax.net/api/v4/projects?deleted=true | jq`
2. When was it deleted? Check the deletion timestamp in the deleted projects list.
3. Is there a local clone elsewhere that has the full history?
   ```bash
   find ~ -type d -name ".git" 2>/dev/null | xargs -I {} dirname {} | xargs -I {} sh -c 'cd {} && git remote -v | grep -l project-name'
   ```

---

## Recovery procedure

### Path A — Within soft-delete window (7 days default)

1. Admin Area → Deleted projects → find the project → click **Restore**.
2. Verify:
   ```bash
   git clone https://platform.helixstax.net/<group>/<project>.git /tmp/verify
   cd /tmp/verify && git log --oneline | head
   ```
3. Confirm ArgoCD and dependent systems can reach it:
   ```bash
   kubectl -n argocd rollout restart deployment argocd-repo-server
   ```
4. Stop here if successful.

### Path B — Past soft-delete window, local clone exists

1. Identify the most-recent local clone (check `git log` on each for the latest commit):
   ```bash
   cd /path/to/clone
   git log --oneline | head -5
   ```
2. Create a new project in GitLab (matching the original namespace/path exactly):
   - UI: New project → Create blank project
   - Or API:
     ```bash
     curl -X POST -H "PRIVATE-TOKEN: $GITLAB_ROOT_PAT" \
       -F "path=<project-name>" \
       -F "namespace_id=<group-id>" \
       https://platform.helixstax.net/api/v4/projects
     ```
3. Push all refs from the local clone:
   ```bash
   cd /path/to/clone
   git remote set-url origin https://platform.helixstax.net/<group>/<project>.git
   git push --all origin
   git push --tags origin
   ```
4. Manually restore issues, MRs, wiki, and CI variables if they existed:
   - Issues / MRs: lost unless a backup exists; reconstruct from memory or external tracking (ClickUp)
   - Wiki: separate git repo at `<project>.wiki.git` — push from any wiki clone
   - CI variables: re-enter manually from CF Secrets Store

### Path C — Past soft-delete window, no local clone, restic backup exists

1. SSH to GitLab VPS.
2. Restore specific repo from restic:
   ```bash
   ssh ubuntu@15.204.119.241 <<'EOF'
   sudo restic -r b2:helix-stax-backups:gitlab snapshots --last
   # Identify snapshot ID that contains the project
   sudo restic -r b2:helix-stax-backups:gitlab restore <SNAPSHOT_ID> \
     --target /tmp/restore \
     --include "/var/opt/gitlab/git-data/repositories/@hashed/<hash-path>"
   EOF
   ```
3. GitLab uses hashed storage — finding the right `@hashed/` path requires the original project ID. If unknown, restore the full `git-data/` and search by reflog:
   ```bash
   sudo restic -r b2:helix-stax-backups:gitlab restore <SNAPSHOT_ID> \
     --target /tmp/restore \
     --include "/var/opt/gitlab/git-data/"
   ```
4. Rebuild the project metadata via `gitlab-rails runner` — this is complex. Consider recreating the project empty and pushing from the restored bare repo:
   ```bash
   # Clone the bare repo locally, then push to a newly-created project
   git clone /tmp/restore/var/opt/gitlab/git-data/repositories/@hashed/xx/yy/hash.git /tmp/local
   cd /tmp/local
   git remote set-url origin https://platform.helixstax.net/<group>/<project>.git
   git push --all origin
   git push --tags origin
   ```

### Path D — Nothing to restore from

Accept data loss. Document what's gone. Reconstruct from memory + related artifacts (ClickUp, PRs on GitHub mirror if any).

---

## Verification

1. Project listed in GitLab UI:
   ```bash
   curl -H "PRIVATE-TOKEN: $PAT" \
     https://platform.helixstax.net/api/v4/projects/<group>%2F<project> | jq .path_with_namespace
   ```
2. Commit history matches expected HEAD from the clone you pushed.
3. ArgoCD can pull:
   ```bash
   argocd repo list
   argocd app sync <app-name>
   ```
4. CI pipeline runs on a test commit.

---

## Post-recovery

- **audience::compliance** — Log the incident, including: who deleted, when, recovery path used, data loss (if any).
- Review who has `Owner` / `Maintainer` roles — reduce blast radius.
- Enable GitLab's "prevent project deletion" admin setting if available in your tier.
- Consider setting `deletion_adjourned_period` to the max allowed (typically 90 days in newer GitLab versions).
- Add an off-GitLab mirror for critical repos (mirror to GitHub or a second private git host).

---

## Related runbooks

- [gitlab-origin-vps-dies.md](gitlab-origin-vps-dies.md) — If the whole VPS is gone
- [all-git-history-corrupted.md](all-git-history-corrupted.md) — If history is corrupt but projects exist
- [origin-restore-drill.md](../origin-restore-drill.md) — Restore procedure reference (on `feat/origin-backups-restic-b2` branch)
