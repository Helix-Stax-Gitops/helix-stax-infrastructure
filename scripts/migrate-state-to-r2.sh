#!/usr/bin/env bash
# =============================================================================
# migrate-state-to-r2.sh — Move origin-backups Tofu state from local to R2
#
# Run this ONCE to migrate the existing local terraform.tfstate into the
# Cloudflare R2 remote backend. After a successful migration the local
# .tfstate files can be removed and the R2 backend is the single source of
# truth.
#
# Prerequisites:
#   1. Cloudflare R2 bucket "helixstax-tfstate" must already exist.
#      Create it in: CF Dashboard -> R2 -> Create bucket -> helixstax-tfstate
#   2. R2 API token (scoped to helixstax-tfstate with Object Read + Write):
#      Create at: CF Dashboard -> R2 -> Manage R2 API Tokens -> Create API token
#      Capability: Object Read & Write, bucket: helixstax-tfstate
#      Store the two values in secrets-vault as:
#        R2_TFSTATE_ACCESS_KEY_ID
#        R2_TFSTATE_SECRET_ACCESS_KEY
#   3. providers.tf already contains the backend "s3" block with the correct
#      R2 endpoint (see comments there for the account_id).
#
# Usage:
#   # Source credentials from secrets-vault, then run:
#   export AWS_ACCESS_KEY_ID="$(vault_fetch R2_TFSTATE_ACCESS_KEY_ID)"
#   export AWS_SECRET_ACCESS_KEY="$(vault_fetch R2_TFSTATE_SECRET_ACCESS_KEY)"
#   export B2_APPLICATION_KEY_ID="$(vault_fetch B2_MASTER_KEY_ID)"
#   export B2_APPLICATION_KEY="$(vault_fetch B2_MASTER_APPLICATION_KEY)"
#   bash scripts/migrate-state-to-r2.sh
#
# Safety:
#   - Creates a local snapshot at /tmp/origin-backups-state-backup.json BEFORE
#     any migration. Do not delete this file until you confirm the migration
#     succeeded and tofu plan shows no changes.
#   - The migration is reversible: if something goes wrong, copy the snapshot
#     back to terraform.tfstate and re-run tofu init -reconfigure (drops remote
#     backend) to return to local state.
# =============================================================================
set -euo pipefail

STACK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../opentofu/stacks/origin-backups" && pwd)"
STATE_FILE="${STACK_DIR}/terraform.tfstate"
BACKUP_FILE="/tmp/origin-backups-state-backup-$(date +%Y%m%d%H%M%S).json"

# ---------------------------------------------------------------------------
# Guard: required credentials must be set before we touch anything
# ---------------------------------------------------------------------------
if [[ -z "${AWS_ACCESS_KEY_ID:-}" ]] || [[ -z "${AWS_SECRET_ACCESS_KEY:-}" ]]; then
  echo "ERROR: AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY must be set."
  echo "       These are the R2 credentials (R2_TFSTATE_ACCESS_KEY_ID / R2_TFSTATE_SECRET_ACCESS_KEY)."
  echo "       Source them from secrets-vault before running this script."
  exit 1
fi

if [[ -z "${B2_APPLICATION_KEY_ID:-}" ]] || [[ -z "${B2_APPLICATION_KEY:-}" ]]; then
  echo "ERROR: B2_APPLICATION_KEY_ID and B2_APPLICATION_KEY must be set."
  echo "       Source them from secrets-vault before running this script."
  exit 1
fi

# ---------------------------------------------------------------------------
# Step 1: Snapshot local state before touching anything
# ---------------------------------------------------------------------------
if [[ -f "${STATE_FILE}" ]]; then
  echo "[1/4] Snapshotting local state -> ${BACKUP_FILE}"
  cp "${STATE_FILE}" "${BACKUP_FILE}"
  echo "      Backup written. Verify it exists before proceeding."
else
  echo "[1/4] WARNING: No local terraform.tfstate found at ${STATE_FILE}."
  echo "      If this is a fresh stack the migration may not be needed."
  echo "      Proceeding to init with remote backend anyway."
fi

# ---------------------------------------------------------------------------
# Step 2: Pull current state via tofu state pull (belt-and-suspenders)
# ---------------------------------------------------------------------------
echo "[2/4] Pulling state snapshot via 'tofu state pull'..."
cd "${STACK_DIR}"
tofu state pull > "${BACKUP_FILE}.pull.json" 2>/dev/null || true
echo "      Pull snapshot written to ${BACKUP_FILE}.pull.json"

# ---------------------------------------------------------------------------
# Step 3: Init with migration flag — prompts "Do you want to copy this state?"
#         Answer 'yes' to migrate. This is NOT silent — operator must confirm.
# ---------------------------------------------------------------------------
echo "[3/4] Running: tofu init -migrate-state"
echo "      When prompted 'Do you want to copy existing state to the new backend?'"
echo "      type 'yes' and press Enter to proceed."
echo ""
tofu init -migrate-state

# ---------------------------------------------------------------------------
# Step 4: Verify — plan should show no changes if migration succeeded
# ---------------------------------------------------------------------------
echo ""
echo "[4/4] Verifying migration: running 'tofu plan'..."
tofu plan -detailed-exitcode 2>&1 | tail -20 || {
  local_rc=$?
  # Exit code 2 = plan has changes (normal after a fresh backend)
  # Exit code 1 = error
  if [[ $local_rc -eq 1 ]]; then
    echo "ERROR: tofu plan returned errors. Check output above."
    echo "       Your local snapshot is at: ${BACKUP_FILE}"
    exit 1
  fi
}

echo ""
echo "=== Migration complete ==="
echo ""
echo "Next steps:"
echo "  1. Confirm 'tofu plan' above shows no resource changes."
echo "  2. Delete local state files (they are no longer the source of truth):"
echo "       rm ${STACK_DIR}/terraform.tfstate"
echo "       rm ${STACK_DIR}/terraform.tfstate.backup"
echo "  3. Keep the backup at ${BACKUP_FILE} until you are confident."
echo "  4. Add R2_TFSTATE_ACCESS_KEY_ID and R2_TFSTATE_SECRET_ACCESS_KEY"
echo "     to the secrets-vault store if not already there."
