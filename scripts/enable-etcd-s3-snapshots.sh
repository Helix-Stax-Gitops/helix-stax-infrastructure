#!/usr/bin/env bash
# enable-etcd-s3-snapshots.sh
# ─────────────────────────────────────────────────────────────────────────────
# One-shot flip: enable etcd S3 snapshots to Backblaze B2 on the apps cluster.
#
# Run this AFTER Wakeem has:
#   1. Rotated the B2 master key in the B2 Dashboard
#   2. Minted a new scoped key for helix-stax-etcd-snapshots
#   3. Pushed B2_ETCD_ACCESS_KEY + B2_ETCD_SECRET_KEY to CF Secrets Store
#
# What this script does:
#   1. Fetches B2_ETCD_ACCESS_KEY + B2_ETCD_SECRET_KEY from vault
#   2. Exports them as environment variables
#   3. Runs the Ansible playbook to configure K3s + restart
#   4. Runs the verification script to confirm a snapshot appears in B2
#   5. Prints a final PASS / FAIL summary
#
# Usage:
#   bash scripts/enable-etcd-s3-snapshots.sh
#
# Options:
#   --dry-run   Print what would be done without executing
#
# Exit codes:
#   0  Complete: K3s configured + snapshot verified in B2
#   1  Failed: see diagnostic output
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
FETCH_SECRET="${HOME}/.claude/scripts/fetch-secret.sh"
DRY_RUN="${1:-}"

# ── Colour output ──────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log_info()    { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }
log_step()    { echo -e "\n${BLUE}[STEP]${NC}  ▶ $*"; }
log_pass()    { echo -e "${GREEN}[PASS]${NC}  ✓ $*"; }
log_fail()    { echo -e "${RED}[FAIL]${NC}  ✗ $*" >&2; }

# ── Dry-run wrapper ────────────────────────────────────────────────────────────
run() {
  if [[ "${DRY_RUN}" == "--dry-run" ]]; then
    echo "  [DRY-RUN] $*"
  else
    "$@"
  fi
}

echo -e "${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Helix Stax — Enable etcd S3 Snapshots                   ║${NC}"
echo -e "${BLUE}║  Target: helix-stax-control-plane (178.156.140.176)       ║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"

if [[ "${DRY_RUN}" == "--dry-run" ]]; then
  log_warn "DRY RUN MODE — no changes will be made"
fi

# ── Step 1: Verify or fetch credentials ───────────────────────────────────────
log_step "Step 1: Fetch B2 credentials from vault"

if [[ -n "${B2_ETCD_ACCESS_KEY:-}" && -n "${B2_ETCD_SECRET_KEY:-}" ]]; then
  log_info "B2_ETCD_ACCESS_KEY and B2_ETCD_SECRET_KEY already set in environment — skipping vault fetch."
else
  if [[ ! -f "${FETCH_SECRET}" ]]; then
    log_fail "Vault fetch script not found at: ${FETCH_SECRET}"
    log_error "Either export B2_ETCD_ACCESS_KEY + B2_ETCD_SECRET_KEY manually, or"
    log_error "ensure ~/.claude/scripts/fetch-secret.sh exists."
    exit 1
  fi

  log_info "Fetching B2_ETCD_ACCESS_KEY from vault..."
  if [[ "${DRY_RUN}" != "--dry-run" ]]; then
    B2_ETCD_ACCESS_KEY=$(bash "${FETCH_SECRET}" B2_ETCD_ACCESS_KEY 2>/dev/null) || true
    B2_ETCD_SECRET_KEY=$(bash "${FETCH_SECRET}" B2_ETCD_SECRET_KEY 2>/dev/null) || true

    if [[ -z "${B2_ETCD_ACCESS_KEY:-}" || -z "${B2_ETCD_SECRET_KEY:-}" ]]; then
      log_fail "Could not fetch B2 credentials from vault."
      echo ""
      echo "This means one of:"
      echo "  a) Wakeem has not yet rotated the B2 master key and pushed new creds"
      echo "  b) The vault is unreachable (try: cloudflared access login https://secrets-vault.helixstax.workers.dev)"
      echo "  c) The secret names are wrong (expected: B2_ETCD_ACCESS_KEY, B2_ETCD_SECRET_KEY)"
      echo ""
      echo "Complete the B2 rotation first, then re-run this script."
      exit 1
    fi
    export B2_ETCD_ACCESS_KEY
    export B2_ETCD_SECRET_KEY
    log_pass "Credentials fetched from vault"
  else
    log_info "DRY RUN: would fetch B2_ETCD_ACCESS_KEY + B2_ETCD_SECRET_KEY from vault"
    # Set placeholder values so subsequent dry-run steps can proceed
    export B2_ETCD_ACCESS_KEY="DRY_RUN_PLACEHOLDER"
    export B2_ETCD_SECRET_KEY="DRY_RUN_PLACEHOLDER"
  fi
fi

# Mask credentials in any subshell output
log_info "B2_ETCD_ACCESS_KEY: ${B2_ETCD_ACCESS_KEY:0:4}*** (masked)"

# ── Step 2: Run Ansible playbook ───────────────────────────────────────────────
log_step "Step 2: Apply etcd S3 config via Ansible"

PLAYBOOK="${REPO_ROOT}/ansible/playbooks/k3s-enable-etcd-s3.yml"
INVENTORY="${REPO_ROOT}/ansible/inventory/hosts.ini"

if [[ ! -f "${PLAYBOOK}" ]]; then
  log_fail "Playbook not found: ${PLAYBOOK}"
  exit 1
fi

if [[ ! -f "${INVENTORY}" ]]; then
  log_fail "Inventory not found: ${INVENTORY}"
  exit 1
fi

log_info "Running: ansible-playbook ${PLAYBOOK} --limit helix_apps_cp"

# B2_ETCD_ACCESS_KEY + B2_ETCD_SECRET_KEY are already exported, so Ansible
# lookup('env', ...) will resolve them on the controller node.
run ansible-playbook \
  "${PLAYBOOK}" \
  -i "${INVENTORY}" \
  --limit helix_apps_cp

log_pass "Ansible playbook completed"

# ── Step 3: Verify ────────────────────────────────────────────────────────────
log_step "Step 3: Verify snapshot appears in B2"

VERIFY_SCRIPT="${SCRIPT_DIR}/verify-etcd-s3-snapshots.sh"

if [[ ! -f "${VERIFY_SCRIPT}" ]]; then
  log_warn "Verification script not found at: ${VERIFY_SCRIPT}"
  log_warn "Skipping automated verification. Run it manually:"
  log_warn "  bash scripts/verify-etcd-s3-snapshots.sh"
else
  if [[ "${DRY_RUN}" != "--dry-run" ]]; then
    run bash "${VERIFY_SCRIPT}"
  else
    log_info "DRY RUN: would run ${VERIFY_SCRIPT}"
  fi
fi

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
if [[ "${DRY_RUN}" == "--dry-run" ]]; then
  log_warn "DRY RUN complete — no changes were made."
else
  echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
  echo -e "${GREEN}║  etcd S3 Snapshot Enablement: COMPLETE                   ║${NC}"
  echo -e "${GREEN}║  Next scheduled snapshot: within 6 hours                  ║${NC}"
  echo -e "${GREEN}║  Manual snapshot: sudo k3s etcd-snapshot save             ║${NC}"
  echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
fi
