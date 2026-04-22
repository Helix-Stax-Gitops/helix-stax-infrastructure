#!/usr/bin/env bash
# verify-etcd-s3-snapshots.sh
# ─────────────────────────────────────────────────────────────────────────────
# Verifies that etcd S3 snapshots are working on helix-stax-control-plane.
#
# What this does:
#   1. SSH to the apps cluster CP node
#   2. Verify --etcd-s3 flag is present in running K3s process
#   3. Trigger a manual snapshot with a timestamped name
#   4. Wait up to 60 seconds for the snapshot to appear
#   5. Use B2 S3-compat API to list snapshots in the bucket
#   6. Confirm the new snapshot is present
#   7. Report PASS or FAIL with specific diagnostics
#
# Prerequisites:
#   - B2_ETCD_ACCESS_KEY and B2_ETCD_SECRET_KEY in environment
#   - aws CLI installed locally (or aws-cli via Python)
#   - SSH access to 178.156.140.176:2222
#
# Usage:
#   export B2_ETCD_ACCESS_KEY=<key_id>
#   export B2_ETCD_SECRET_KEY=<app_key>
#   bash scripts/verify-etcd-s3-snapshots.sh
#
# Exit codes:
#   0  PASS — snapshot found in B2
#   1  FAIL — see diagnostic output
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

# ── Constants ─────────────────────────────────────────────────────────────────
CP_HOST="178.156.140.176"
CP_SSH_PORT="2222"
CP_USER="wakeem"
SSH_KEY="${HOME}/.ssh/id_ed25519"
B2_BUCKET="helix-stax-etcd-snapshots"
B2_ENDPOINT="https://s3.us-east-005.backblazeb2.com"
B2_REGION="us-east-005"
SNAPSHOT_NAME="verify-$(date +%s)"
WAIT_SECONDS=60
POLL_INTERVAL=5

# ── Colour output ──────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log_info()    { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }
log_step()    { echo -e "\n${BLUE}[STEP]${NC}  ▶ $*"; }
log_pass()    { echo -e "${GREEN}[PASS]${NC}  ✓ $*"; }
log_fail()    { echo -e "${RED}[FAIL]${NC}  ✗ $*" >&2; }

# ── Cleanup ────────────────────────────────────────────────────────────────────
OVERALL_RESULT=0
cleanup() {
  if [[ $OVERALL_RESULT -ne 0 ]]; then
    echo ""
    log_fail "Verification FAILED. Diagnostics above."
    echo ""
    echo "Common causes:"
    echo "  - B2 credentials not yet pushed to vault / not exported"
    echo "  - K3s not restarted after enabling S3 (run playbook again)"
    echo "  - Bucket name mismatch (expected: ${B2_BUCKET})"
    echo "  - B2 scoped key missing writeFiles/listFiles/readFiles/listBuckets permission"
    echo ""
    echo "Run: bash scripts/enable-etcd-s3-snapshots.sh   (to re-apply config)"
  fi
}
trap cleanup EXIT

# ── SSH helper ─────────────────────────────────────────────────────────────────
ssh_cmd() {
  ssh -i "${SSH_KEY}" -p "${CP_SSH_PORT}" \
    -o StrictHostKeyChecking=no \
    -o ConnectTimeout=15 \
    -o BatchMode=yes \
    "${CP_USER}@${CP_HOST}" "$@"
}

# ── Prerequisite checks ────────────────────────────────────────────────────────
log_step "Step 1: Prerequisite checks"

# B2 credentials
if [[ -z "${B2_ETCD_ACCESS_KEY:-}" || -z "${B2_ETCD_SECRET_KEY:-}" ]]; then
  log_fail "B2_ETCD_ACCESS_KEY or B2_ETCD_SECRET_KEY is not set."
  log_error "Run: bash scripts/enable-etcd-s3-snapshots.sh"
  OVERALL_RESULT=1
  exit 1
fi
log_info "B2 credentials: SET"

# aws CLI (needed for S3-compat listing)
if ! command -v aws &>/dev/null; then
  log_fail "aws CLI not found. Install it: pip install awscli"
  OVERALL_RESULT=1
  exit 1
fi
log_info "aws CLI: found ($(aws --version 2>&1 | head -1))"

# SSH reachability
if ! ssh_cmd "echo ssh-ok" &>/dev/null; then
  log_fail "Cannot SSH to ${CP_USER}@${CP_HOST}:${CP_SSH_PORT}"
  OVERALL_RESULT=1
  exit 1
fi
log_pass "SSH to ${CP_HOST}: reachable"

# ── Step 2: Verify --etcd-s3 flag in running process ──────────────────────────
log_step "Step 2: Check --etcd-s3 flag in K3s process"

ETCD_S3_IN_PROC=$(ssh_cmd "ps aux | grep '[k]3s server' | grep -c '\\-\\-etcd-s3' || true")
if [[ "${ETCD_S3_IN_PROC}" == "0" || -z "${ETCD_S3_IN_PROC}" ]]; then
  log_fail "--etcd-s3 flag NOT found in running K3s process"
  log_error "K3s was not restarted with S3 flags. Run:"
  log_error "  bash scripts/enable-etcd-s3-snapshots.sh"
  OVERALL_RESULT=1
  exit 1
fi
log_pass "--etcd-s3 flag present in K3s process (count: ${ETCD_S3_IN_PROC})"

# ── Step 3: Trigger manual snapshot ───────────────────────────────────────────
log_step "Step 3: Trigger manual etcd snapshot (name: ${SNAPSHOT_NAME})"

SNAPSHOT_OUTPUT=$(ssh_cmd "sudo /usr/local/bin/k3s etcd-snapshot save --name ${SNAPSHOT_NAME} 2>&1") || true
log_info "Snapshot command output: ${SNAPSHOT_OUTPUT:-<empty>}"
log_info "Waiting up to ${WAIT_SECONDS}s for snapshot to appear in B2..."

# ── Step 4: Poll B2 for the snapshot ─────────────────────────────────────────
log_step "Step 4: Poll B2 bucket for verification snapshot"

SNAPSHOT_FOUND=false
ELAPSED=0

# Export B2 creds as AWS_* for the S3-compat CLI call
export AWS_ACCESS_KEY_ID="${B2_ETCD_ACCESS_KEY}"
export AWS_SECRET_ACCESS_KEY="${B2_ETCD_SECRET_KEY}"

while [[ $ELAPSED -lt $WAIT_SECONDS ]]; do
  BUCKET_CONTENTS=$(aws s3 ls \
    --endpoint-url "${B2_ENDPOINT}" \
    --region "${B2_REGION}" \
    "s3://${B2_BUCKET}/" \
    2>/dev/null || true)

  if echo "${BUCKET_CONTENTS}" | grep -q "${SNAPSHOT_NAME}"; then
    SNAPSHOT_FOUND=true
    break
  fi

  log_info "  (${ELAPSED}s) Snapshot not yet visible — waiting..."
  sleep "${POLL_INTERVAL}"
  ELAPSED=$((ELAPSED + POLL_INTERVAL))
done

# Unset AWS_* credentials from environment
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY

if [[ "${SNAPSHOT_FOUND}" == "false" ]]; then
  log_fail "Snapshot '${SNAPSHOT_NAME}' did NOT appear in B2 within ${WAIT_SECONDS}s"
  log_error ""
  log_error "Bucket contents at time of failure:"
  export AWS_ACCESS_KEY_ID="${B2_ETCD_ACCESS_KEY}"
  export AWS_SECRET_ACCESS_KEY="${B2_ETCD_SECRET_KEY}"
  aws s3 ls \
    --endpoint-url "${B2_ENDPOINT}" \
    --region "${B2_REGION}" \
    "s3://${B2_BUCKET}/" \
    2>/dev/null || log_error "  (could not list bucket — credentials or bucket name issue)"
  unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
  OVERALL_RESULT=1
  exit 1
fi

log_pass "Snapshot '${SNAPSHOT_NAME}' found in B2 bucket '${B2_BUCKET}'"

# ── Step 5: List all snapshots ─────────────────────────────────────────────────
log_step "Step 5: List all snapshots in bucket"

export AWS_ACCESS_KEY_ID="${B2_ETCD_ACCESS_KEY}"
export AWS_SECRET_ACCESS_KEY="${B2_ETCD_SECRET_KEY}"
ALL_SNAPSHOTS=$(aws s3 ls \
  --endpoint-url "${B2_ENDPOINT}" \
  --region "${B2_REGION}" \
  "s3://${B2_BUCKET}/" \
  2>/dev/null || true)
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY

SNAPSHOT_COUNT=$(echo "${ALL_SNAPSHOTS}" | grep -c "snap-" 2>/dev/null || echo "0")
echo "${ALL_SNAPSHOTS}"
log_info "Total snapshots in bucket: ${SNAPSHOT_COUNT}"

# ── Summary ────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  etcd S3 Snapshot Verification: PASS                     ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║  Bucket:    ${B2_BUCKET}           ║${NC}"
echo -e "${GREEN}║  Endpoint:  ${B2_ENDPOINT}  ║${NC}"
echo -e "${GREEN}║  Snapshots: ${SNAPSHOT_COUNT}                                          ║${NC}"
echo -e "${GREEN}║  Verified:  $(date -u +%Y-%m-%dT%H:%M:%SZ)                          ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

OVERALL_RESULT=0
exit 0
