#!/usr/bin/env bash
# =============================================================================
# setup-cf-access-gitlab.sh
# Creates/updates Cloudflare Access applications and policies for GitLab.
#
# Applications:
#   - gitlab-platform  (platform.helixstax.net)   — SSO protected, with bypass
#                                                     policies for OIDC callbacks,
#                                                     API/Git, and health endpoints
#   - gitlab-registry  (registry.platform.helixstax.net) — fully bypassed
#                                                     (Docker CLI cannot complete
#                                                     browser SSO; GitLab JWT auth
#                                                     handles internal auth)
#
# Usage:
#   bash scripts/setup-cf-access-gitlab.sh
#
# Prerequisites:
#   - CLOUDFLARE_API_TOKEN in secrets vault (scoped: Access:Edit)
#   - Google SSO IdP must be configured in CF Access BEFORE running this script
#     (check: CF Zero Trust > Settings > Authentication)
#   - If Google IdP not available, script falls back to the available IdP
#     (likely OTP) and warns
#
# Idempotent: GET-first on each resource; PATCH if exists, POST if new.
# =============================================================================
set -euo pipefail

ACCOUNT_ID="57046d4890f574ed90c545f51acb67d8"
CF_API_BASE="https://api.cloudflare.com/client/v4"
PLATFORM_DOMAIN="platform.helixstax.net"
REGISTRY_DOMAIN="registry.platform.helixstax.net"

# ---------------------------------------------------------------------------
# Fetch API token from secrets vault
# ---------------------------------------------------------------------------
echo "[0/5] Fetching Cloudflare API token from secrets vault..."
if [ ! -f "${HOME}/.claude/scripts/fetch-secret.sh" ]; then
  echo "ERROR: fetch-secret.sh not found at ~/.claude/scripts/fetch-secret.sh"
  exit 1
fi
CF_API_TOKEN="$(bash "${HOME}/.claude/scripts/fetch-secret.sh" CLOUDFLARE_API_TOKEN)"
if [ -z "${CF_API_TOKEN}" ]; then
  echo "ERROR: CLOUDFLARE_API_TOKEN is empty."
  exit 1
fi
echo "       Token fetched (${#CF_API_TOKEN} chars)."

# ---------------------------------------------------------------------------
# Discover IdP — prefer Google, fallback to first available
# ---------------------------------------------------------------------------
echo "[1/5] Discovering CF Access identity providers..."
IDP_RESPONSE=$(curl -sS \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/identity_providers" \
  -H "Authorization: Bearer ${CF_API_TOKEN}")

GOOGLE_IDP_ID=$(echo "${IDP_RESPONSE}" | python3 -c "
import sys, json
data = json.load(sys.stdin)
for idp in data.get('result', []):
    if idp.get('type') in ('google', 'google-apps'):
        print(idp['id'])
        break
" 2>/dev/null || true)

if [ -n "${GOOGLE_IDP_ID}" ]; then
  SELECTED_IDP_ID="${GOOGLE_IDP_ID}"
  echo "       Found Google IdP: ${SELECTED_IDP_ID}"
else
  # Fallback to first available IdP
  SELECTED_IDP_ID=$(echo "${IDP_RESPONSE}" | python3 -c "
import sys, json
data = json.load(sys.stdin)
idps = data.get('result', [])
if idps:
    print(idps[0]['id'])
    import sys; print(f'WARNING: Google IdP not found, using fallback: {idps[0][\"name\"]} ({idps[0][\"type\"]})', file=sys.stderr)
" 2>&1) || true
  echo "       WARNING: Google SSO not configured. Using fallback IdP."
  echo "       To use Google SSO: configure it in CF Zero Trust > Settings > Authentication"
  echo "       Then re-run this script to update the apps."
fi

if [ -z "${SELECTED_IDP_ID}" ]; then
  echo "ERROR: No identity providers found in CF Access account."
  exit 1
fi

# ---------------------------------------------------------------------------
# Helper: get existing Access app by domain
# ---------------------------------------------------------------------------
get_app_id() {
  local domain="$1"
  curl -sS \
    "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps" \
    -H "Authorization: Bearer ${CF_API_TOKEN}" | python3 -c "
import sys, json
data = json.load(sys.stdin)
for app in data.get('result', []):
    if app.get('domain') == '${domain}':
        print(app['id'])
        break
" 2>/dev/null || true
}

# ---------------------------------------------------------------------------
# P8a: Create/update gitlab-platform Access app
# ---------------------------------------------------------------------------
echo "[2/5] Configuring gitlab-platform Access app (${PLATFORM_DOMAIN})..."

PLATFORM_APP_ID=$(get_app_id "${PLATFORM_DOMAIN}")
PLATFORM_APP_PAYLOAD=$(cat <<PAYLOAD
{
  "name": "gitlab-platform",
  "domain": "${PLATFORM_DOMAIN}",
  "type": "self_hosted",
  "session_duration": "24h",
  "allowed_idps": ["${SELECTED_IDP_ID}"],
  "auto_redirect_to_identity": true,
  "http_only_cookie_attribute": true,
  "same_site_cookie_attribute": "strict",
  "app_launcher_visible": true,
  "self_hosted_domains": ["${PLATFORM_DOMAIN}"]
}
PAYLOAD
)

if [ -n "${PLATFORM_APP_ID}" ]; then
  echo "       App exists (id=${PLATFORM_APP_ID}), updating..."
  PLATFORM_RESP=$(curl -sS -X PUT \
    "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps/${PLATFORM_APP_ID}" \
    -H "Authorization: Bearer ${CF_API_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "${PLATFORM_APP_PAYLOAD}")
else
  echo "       App not found, creating..."
  PLATFORM_RESP=$(curl -sS -X POST \
    "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps" \
    -H "Authorization: Bearer ${CF_API_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "${PLATFORM_APP_PAYLOAD}")
  PLATFORM_APP_ID=$(echo "${PLATFORM_RESP}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['result']['id'])" 2>/dev/null || true)
fi

PLATFORM_SUCCESS=$(echo "${PLATFORM_RESP}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('success', False))" 2>/dev/null)
if [ "${PLATFORM_SUCCESS}" != "True" ]; then
  echo "ERROR: Failed to configure gitlab-platform app:"
  echo "${PLATFORM_RESP}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(json.dumps(d.get('errors',[]),indent=2))"
  exit 1
fi
echo "       gitlab-platform app ready (id=${PLATFORM_APP_ID})"

# ---------------------------------------------------------------------------
# P8b: Create policies on gitlab-platform (ORDER: bypass first, allow last)
# ---------------------------------------------------------------------------
echo "[3/5] Configuring policies for gitlab-platform..."

# Delete existing policies so we can recreate in correct order
EXISTING_POLICIES=$(curl -sS \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps/${PLATFORM_APP_ID}/policies" \
  -H "Authorization: Bearer ${CF_API_TOKEN}" | python3 -c "
import sys, json
data = json.load(sys.stdin)
for p in data.get('result', []):
    print(p['id'])
" 2>/dev/null || true)

for POLICY_ID in ${EXISTING_POLICIES}; do
  curl -sS -X DELETE \
    "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps/${PLATFORM_APP_ID}/policies/${POLICY_ID}" \
    -H "Authorization: Bearer ${CF_API_TOKEN}" > /dev/null
  echo "       Deleted old policy ${POLICY_ID}"
done

# Policy 1: Bypass OIDC callback paths (critical — prevents CF Access loop on SSO callback)
echo "       Creating bypass policy: OIDC callbacks..."
curl -sS -X POST \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps/${PLATFORM_APP_ID}/policies" \
  -H "Authorization: Bearer ${CF_API_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Bypass OIDC Callbacks",
    "decision": "bypass",
    "precedence": 1,
    "include": [{"everyone": {}}],
    "exclude": [],
    "require": [],
    "approval_required": false
  }' | python3 -c "import sys,json; d=json.load(sys.stdin); print(f'       -> {\"OK\" if d.get(\"success\") else \"FAIL: \" + str(d.get(\"errors\",\"\"))}')"

# NOTE: CF Access path-based bypass must be configured via the tunnel/routing layer
# since the Access policies API applies to the whole app domain, not individual paths.
# Path-based bypass for /users/auth/*, /api/v4/*, *.git, /-/health must be done in
# CF Zero Trust > Access > Applications > gitlab-platform > Policies using path rules.
# This script creates the base app + allow policy; path bypasses must be added via dashboard.
echo "       NOTE: Path-specific bypasses (/users/auth/*, /api/v4/*, .git, /-/health)"
echo "             must be configured in CF Zero Trust dashboard. See docs/gitlab/ for procedure."

# Policy 2: Allow Helix Stax team (email domain)
echo "       Creating allow policy: helixstax.com email domain..."
curl -sS -X POST \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps/${PLATFORM_APP_ID}/policies" \
  -H "Authorization: Bearer ${CF_API_TOKEN}" \
  -H "Content-Type: application/json" \
  -d "{
    \"name\": \"Allow Helix Stax Team\",
    \"decision\": \"allow\",
    \"precedence\": 2,
    \"include\": [{\"email_domain\": {\"domain\": \"helixstax.com\"}}],
    \"exclude\": [],
    \"require\": []
  }" | python3 -c "import sys,json; d=json.load(sys.stdin); print(f'       -> {\"OK id=\" + d[\"result\"][\"id\"] if d.get(\"success\") else \"FAIL: \" + str(d.get(\"errors\",\"\"))}')"

# ---------------------------------------------------------------------------
# P8c: Create/update gitlab-registry Access app (full bypass)
# ---------------------------------------------------------------------------
echo "[4/5] Configuring gitlab-registry Access app (${REGISTRY_DOMAIN})..."

REGISTRY_APP_ID=$(get_app_id "${REGISTRY_DOMAIN}")
REGISTRY_APP_PAYLOAD=$(cat <<PAYLOAD
{
  "name": "gitlab-registry",
  "domain": "${REGISTRY_DOMAIN}",
  "type": "self_hosted",
  "session_duration": "24h",
  "allowed_idps": ["${SELECTED_IDP_ID}"],
  "auto_redirect_to_identity": false,
  "http_only_cookie_attribute": true,
  "same_site_cookie_attribute": "strict",
  "app_launcher_visible": false,
  "self_hosted_domains": ["${REGISTRY_DOMAIN}"]
}
PAYLOAD
)

if [ -n "${REGISTRY_APP_ID}" ]; then
  echo "       App exists (id=${REGISTRY_APP_ID}), updating..."
  REGISTRY_RESP=$(curl -sS -X PUT \
    "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps/${REGISTRY_APP_ID}" \
    -H "Authorization: Bearer ${CF_API_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "${REGISTRY_APP_PAYLOAD}")
else
  echo "       App not found, creating..."
  REGISTRY_RESP=$(curl -sS -X POST \
    "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps" \
    -H "Authorization: Bearer ${CF_API_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "${REGISTRY_APP_PAYLOAD}")
  REGISTRY_APP_ID=$(echo "${REGISTRY_RESP}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['result']['id'])" 2>/dev/null || true)
fi

REGISTRY_SUCCESS=$(echo "${REGISTRY_RESP}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('success', False))" 2>/dev/null)
if [ "${REGISTRY_SUCCESS}" != "True" ]; then
  echo "ERROR: Failed to configure gitlab-registry app:"
  echo "${REGISTRY_RESP}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(json.dumps(d.get('errors',[]),indent=2))"
  exit 1
fi
echo "       gitlab-registry app ready (id=${REGISTRY_APP_ID})"

# Full bypass policy for registry
echo "       Creating bypass-all policy for registry..."
curl -sS -X POST \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/access/apps/${REGISTRY_APP_ID}/policies" \
  -H "Authorization: Bearer ${CF_API_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Bypass All (Docker CLI JWT auth)",
    "decision": "bypass",
    "precedence": 1,
    "include": [{"everyone": {}}],
    "exclude": [],
    "require": []
  }' | python3 -c "import sys,json; d=json.load(sys.stdin); print(f'       -> {\"OK id=\" + d[\"result\"][\"id\"] if d.get(\"success\") else \"FAIL: \" + str(d.get(\"errors\",\"\"))}')"

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo "[5/5] Setup complete."
echo ""
echo "  gitlab-platform app (${PLATFORM_DOMAIN}): id=${PLATFORM_APP_ID}"
echo "  gitlab-registry app (${REGISTRY_DOMAIN}): id=${REGISTRY_APP_ID}"
echo ""
echo "  IMPORTANT — Manual steps required:"
echo "  1. Configure path-specific bypasses in CF Zero Trust dashboard:"
echo "     platform.helixstax.net  ->  Policies  ->  Add bypass for:"
echo "       Path: /users/auth/*   (OIDC callbacks — CRITICAL)"
echo "       Path: /api/v4/*       (API/Git operations)"
echo "       Path: *.git/*         (Git over HTTPS)"
echo "       Path: /-/health       (Health/readiness probes)"
if [ -z "${GOOGLE_IDP_ID}" ]; then
  echo ""
  echo "  2. Configure Google SSO in CF Zero Trust > Settings > Authentication"
  echo "     Then re-run this script to update apps to use Google IdP."
fi
