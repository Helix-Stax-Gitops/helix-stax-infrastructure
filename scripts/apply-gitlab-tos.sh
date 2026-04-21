#!/usr/bin/env bash
# apply-gitlab-tos.sh
# Applies the GitLab instance Terms of Service, welcome text, and enforces terms
# on the OVH origin (15.204.119.241) via gitlab-rails runner over SSH.
#
# Source of truth: docs/policies/gitlab-instance-tos.md
# Idempotent: safe to re-run. Updates existing ApplicationSetting::Term record.
#
# Usage:
#   bash scripts/apply-gitlab-tos.sh
#
# Prerequisites:
#   - SSH key: ~/.ssh/origin_key (ed25519)
#   - SSH access: wakeem@15.204.119.241 port 2222 with NOPASSWD sudo
#   - GitLab CE 18.x running on OVH origin

set -euo pipefail

ORIGIN_HOST="15.204.119.241"
ORIGIN_PORT="2222"
ORIGIN_USER="wakeem"
SSH_KEY="${HOME}/.ssh/origin_key"
POLICY_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/docs/policies/gitlab-instance-tos.md"
REMOTE_TMP="/tmp/gitlab-tos.md"

if [ ! -f "${SSH_KEY}" ]; then
  echo "ERROR: SSH key not found at ${SSH_KEY}"
  exit 1
fi

if [ ! -f "${POLICY_FILE}" ]; then
  echo "ERROR: Policy file not found at ${POLICY_FILE}"
  echo "Expected: ${POLICY_FILE}"
  exit 1
fi

SSH_OPTS="-i ${SSH_KEY} -p ${ORIGIN_PORT} -o StrictHostKeyChecking=no -o ConnectTimeout=15"

echo "[1/4] Copying policy file to ${ORIGIN_HOST}:${REMOTE_TMP}..."
scp ${SSH_OPTS} "${POLICY_FILE}" "${ORIGIN_USER}@${ORIGIN_HOST}:${REMOTE_TMP}"
ssh ${SSH_OPTS} "${ORIGIN_USER}@${ORIGIN_HOST}" "sudo chmod 644 ${REMOTE_TMP}"
echo "      Done."

echo "[2/4] Running gitlab-rails runner to apply settings..."
ssh ${SSH_OPTS} "${ORIGIN_USER}@${ORIGIN_HOST}" 'sudo gitlab-rails runner - << '"'"'RUBY_SCRIPT'"'"'
content = File.read("/tmp/gitlab-tos.md")

# Extract ToS section: from heading through section 10, ending before New User Welcome Text block
tos_match = content.match(/## Helix Stax GitLab Terms of Service\n(.*?)\n---\n\n# New User Welcome Text/m)
unless tos_match
  $stderr.puts "ERROR: Could not extract ToS section from /tmp/gitlab-tos.md"
  exit 1
end
tos_text = "## Helix Stax GitLab Terms of Service\n" + tos_match[1].rstrip

# Extract welcome section: from heading through close, ending before Open Items block
welcome_match = content.match(/## Welcome to the Helix Stax platform\n(.*?)\n---\n\n## Open Items/m)
unless welcome_match
  $stderr.puts "ERROR: Could not extract Welcome section from /tmp/gitlab-tos.md"
  exit 1
end
welcome_text = "## Welcome to the Helix Stax platform\n" + welcome_match[1].rstrip

# Update ApplicationSetting::Term (holds the ToS markdown shown on /-/terms)
term = ApplicationSetting::Term.last
unless term
  $stderr.puts "ERROR: No ApplicationSetting::Term record found"
  exit 1
end
term.terms = tos_text
term.save!
puts "  ToS updated in ApplicationSetting::Term (id=#{term.id}, #{tos_text.length} chars)"

# Update ApplicationSetting (after_sign_up_text + enforce_terms)
settings = ApplicationSetting.current
settings.after_sign_up_text = welcome_text
settings.enforce_terms = true
settings.save!
puts "  after_sign_up_text updated (#{welcome_text.length} chars)"
puts "  enforce_terms: #{ApplicationSetting.current.enforce_terms}"
puts "  SUCCESS"
RUBY_SCRIPT
'

echo "[3/4] Verifying settings via DB read..."
VERIFY_OUT=$(ssh ${SSH_OPTS} "${ORIGIN_USER}@${ORIGIN_HOST}" 'sudo gitlab-rails runner - << '"'"'RUBY_SCRIPT'"'"'
s = ApplicationSetting.current
t = ApplicationSetting::Term.last
ok = s.enforce_terms &&
     t.terms.include?("Helix Stax GitLab Terms of Service") &&
     t.terms.include?("### 10.") &&
     s.after_sign_up_text.include?("security@helixstax.com")
puts ok ? "VERIFY:OK" : "VERIFY:FAIL"
puts "enforce_terms=#{s.enforce_terms} tos_chars=#{t.terms.length} welcome_chars=#{s.after_sign_up_text.length}"
RUBY_SCRIPT
' 2>&1)
echo "      ${VERIFY_OUT}"

if echo "${VERIFY_OUT}" | grep -q "VERIFY:OK"; then
  echo "[4/4] External check — sign-in page references terms link..."
  TERMS_LINK=$(curl -s --max-time 15 "https://platform.helixstax.net/users/sign_in" | grep -o "/-/users/terms" | head -1 || true)
  if [ "${TERMS_LINK}" = "/-/users/terms" ]; then
    echo "      Sign-in page contains /-/users/terms link. All checks passed."
  else
    echo "      WARNING: /-/users/terms link not found on sign-in page. Check CF cache or Cloudflare tunnel."
  fi
  echo ""
  echo "COMPLETE: GitLab ToS, welcome text, and enforce_terms applied successfully."
  echo "Source: ${POLICY_FILE}"
else
  echo "FAIL: Verification failed. Review output above."
  exit 1
fi
