# backup_restic_b2

Ansible role: GitLab CE backup via Restic to Backblaze B2.

Replaces `roles/backup_hetzner` (deprecated — see that role's README).

## What it does

1. Installs `restic` from EPEL (AlmaLinux 9)
2. Creates `/etc/restic/b2.env` (0600 root:root) with B2 credentials and restic password
3. Installs `/usr/local/bin/restic-backup.sh` (0700 root:root)
4. Installs `restic-backup.service` + `restic-backup.timer` systemd units
5. Initialises the restic repository in B2 (idempotent — skips if already exists)
6. Runs first backup to verify connectivity
7. Enables and starts the timer (daily 02:00 UTC)

## Security improvement over backup_hetzner

`backup_hetzner` wrote an unencrypted tar to `/tmp` before OpenSSL-encrypting it,
creating a race-window where backup data was plaintext on disk.

This role uses `restic backup` which streams data directly to B2 with client-side
encryption. No unencrypted intermediate file is written to disk at any point.

## Required variables

Set in `host_vars/<hostname>.yml` (values sourced from secrets-vault at runtime):

```yaml
restic_b2_account_id: "{{ lookup('env', 'B2_ORIGIN_ACCOUNT_ID') | mandatory }}"
restic_b2_application_key: "{{ lookup('env', 'B2_ORIGIN_APPLICATION_KEY') | mandatory }}"
restic_password: "{{ lookup('env', 'RESTIC_PASSWORD_ORIGIN') | mandatory }}"
```

**CRITICAL**: `RESTIC_PASSWORD_ORIGIN` is the ONLY key that can decrypt backup data.
Store a paper copy in a physical safe. Losing this password means losing all backups.

## Retention policy

Defaults (override in host_vars):

| Variable | Default | Meaning |
|----------|---------|---------|
| `restic_keep_daily` | 7 | Keep last 7 daily snapshots |
| `restic_keep_weekly` | 4 | Keep last 4 weekly snapshots |
| `restic_keep_monthly` | 12 | Keep last 12 monthly snapshots |

## Disaster recovery

### Prerequisites

- Restic installed: `dnf install -y restic` (EPEL)
- B2 credentials available
- `RESTIC_PASSWORD_ORIGIN` from paper copy in safe

### List snapshots

```bash
source /etc/restic/b2.env
restic snapshots
```

### Restore latest snapshot to bare metal

```bash
# On the replacement server, with fresh GitLab CE installed (same version):
source /etc/restic/b2.env

# Restore /etc/gitlab and /var/opt/gitlab/backups
restic restore latest --target / --include /etc/gitlab --include /var/opt/gitlab/backups

# Stop GitLab
gitlab-ctl stop

# Find the backup file
ls /var/opt/gitlab/backups/
# e.g. 1713100000_2026_04_15_17.5.1_gitlab_backup.tar

# Run GitLab restore (replace timestamp with actual value)
gitlab-backup restore BACKUP=1713100000_2026_04_15_17.5.1

# Restart and verify
gitlab-ctl start
gitlab-rake gitlab:check SANITIZE=true
```

### Restore specific snapshot by tag

```bash
source /etc/restic/b2.env

# List snapshots with tag
restic snapshots --tag gitlab-config

# Restore specific snapshot
restic restore <snapshot-id> --target /
```

## Verifying backups

```bash
# Check repository integrity
source /etc/restic/b2.env
restic check

# List snapshots
restic snapshots

# View systemd timer status
systemctl status restic-backup.timer
systemctl list-timers restic-backup.timer

# View last backup logs
journalctl -u restic-backup --since "24 hours ago"
```

## Manual backup run

```bash
systemctl start restic-backup.service
# or
bash /usr/local/bin/restic-backup.sh
```
