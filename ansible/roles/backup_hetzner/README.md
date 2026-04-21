# backup_hetzner — DEPRECATED

> **This role is deprecated. Use `roles/backup_restic_b2` instead.**

## Why deprecated

`tasks/main.yml` lines 9-14 write an unencrypted tar archive of `/etc`, `/root`,
`/opt`, etc. to `/tmp` before running OpenSSL encryption. This creates a
race-window data leak: any process or user that can read `/tmp` during the backup
window sees plaintext backup data (including credentials, SSH keys, and configs).

The replacement role (`backup_restic_b2`) uses `restic backup` which streams
data directly to Backblaze B2 with client-side encryption — no plaintext
intermediate file is ever written to disk.

## Migration

Replace this role in your playbook:

```yaml
# Before (DEPRECATED)
roles:
  - backup_hetzner

# After
roles:
  - backup_restic_b2
```

Set the required vars in host_vars — see `roles/backup_restic_b2/README.md`.

## Deletion

This role directory will be removed after all playbooks referencing it are
migrated and verified. Do not add new usages.
