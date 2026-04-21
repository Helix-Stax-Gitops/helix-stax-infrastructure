# origin-backups — OpenTofu Stack

Provisions the Backblaze B2 bucket and scoped application key used for
Restic backups of the OVH origin (GitLab CE host).

## What This Stack Manages

| Resource | Value |
|----------|-------|
| B2 bucket | `helixstax-origin-backups` |
| Scoped key name | `restic-origin` |
| Key permissions | `writeFiles`, `listFiles`, `readFiles`, `listBuckets` (NO `deleteFiles`) |
| Retention | 90-day file lifecycle on hiding |
| State backend | Cloudflare R2 (`helixstax-tfstate/origin-backups/terraform.tfstate`) |

## Remote State Backend

State is stored in Cloudflare R2 (`helixstax-tfstate` bucket). R2 is used
instead of co-hosting state in B2 so that a B2 compromise cannot wipe both
backups and the state that describes them.

**Backend credentials** (S3-compatible R2 API token, scoped to `helixstax-tfstate`):

| Secret name (vault) | Env var at runtime |
|---------------------|--------------------|
| `R2_TFSTATE_ACCESS_KEY_ID` | `AWS_ACCESS_KEY_ID` |
| `R2_TFSTATE_SECRET_ACCESS_KEY` | `AWS_SECRET_ACCESS_KEY` |

The R2 bucket and token are created manually in the Cloudflare dashboard
(R2 API tokens cannot be created via the CF API). See "First-Time Setup"
below.

## Prerequisites

### Cloudflare R2 Bucket (one-time)

1. CF Dashboard -> R2 -> Create bucket -> name: `helixstax-tfstate`
2. CF Dashboard -> R2 -> Manage R2 API Tokens -> Create API token:
   - Label: `helix-tfstate-rw`
   - Permissions: Object Read & Write
   - Bucket: `helixstax-tfstate` (specific bucket, not all)
3. Store the resulting **Access Key ID** and **Secret Access Key** in
   secrets-vault as `R2_TFSTATE_ACCESS_KEY_ID` and
   `R2_TFSTATE_SECRET_ACCESS_KEY`.

### B2 Provider Credentials

| Secret name (vault) | Env var at runtime | Purpose |
|---------------------|--------------------|---------|
| `B2_MASTER_KEY_ID` | `B2_APPLICATION_KEY_ID` | B2 master key — provision resources |
| `B2_MASTER_APPLICATION_KEY` | `B2_APPLICATION_KEY` | B2 master secret |

## Running the Stack

```bash
# Source all required credentials
export AWS_ACCESS_KEY_ID="$(vault_fetch R2_TFSTATE_ACCESS_KEY_ID)"
export AWS_SECRET_ACCESS_KEY="$(vault_fetch R2_TFSTATE_SECRET_ACCESS_KEY)"
export B2_APPLICATION_KEY_ID="$(vault_fetch B2_MASTER_KEY_ID)"
export B2_APPLICATION_KEY="$(vault_fetch B2_MASTER_APPLICATION_KEY)"

cd opentofu/stacks/origin-backups

# Init (resolves backend + providers)
tofu init

# Plan
tofu plan

# Apply
tofu apply
```

## State Migration (First-Time Only)

If the stack previously used local state (`terraform.tfstate`), migrate it:

```bash
bash scripts/migrate-state-to-r2.sh
```

The script:
1. Snapshots local state to `/tmp/` before touching anything.
2. Runs `tofu init -migrate-state` (interactive — prompts for confirmation).
3. Runs `tofu plan` to verify the migration produced no resource changes.

After migration, delete local state files:
```bash
rm opentofu/stacks/origin-backups/terraform.tfstate
rm opentofu/stacks/origin-backups/terraform.tfstate.backup
```

Both filenames are gitignored so they will never be committed accidentally.

## Outputs

After apply, push the scoped key outputs to secrets-vault:

```bash
SCOPED_KEY_ID=$(tofu output -raw b2_key_id)
SCOPED_APP_KEY=$(tofu output -raw b2_application_key_raw)

# From shared/cloudflare-workers/secrets-vault:
npx wrangler secrets-store secret update 76b8b700e1a544659920dc3a843f9626 \
  --name B2_ORIGIN_ACCOUNT_ID --value "$SCOPED_KEY_ID" --scopes workers --remote
npx wrangler secrets-store secret update 76b8b700e1a544659920dc3a843f9626 \
  --name B2_ORIGIN_APPLICATION_KEY --value "$SCOPED_APP_KEY" --scopes workers --remote
```

## Security Notes

- The scoped B2 key intentionally excludes `deleteFiles` — backups cannot
  be deleted even if the key is compromised.
- R2 and B2 are separate vendors by design — a B2 incident does not
  affect Tofu state, and vice versa.
- The `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` env vars are reused
  by both R2 (state) and B2 (provider) at runtime — set them to the R2
  values before `tofu init`/`plan`/`apply`. The B2 provider uses its own
  `B2_APPLICATION_KEY_ID` / `B2_APPLICATION_KEY` env vars, which are
  separate.
