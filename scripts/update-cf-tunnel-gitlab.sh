#!/usr/bin/env bash
# =============================================================================
# update-cf-tunnel-gitlab.sh
# Updates the Cloudflare tunnel remote config to route platform.helixstax.net
# to the GitLab CE systemd service on the target host.
#
# Usage:
#   # OVH origin (host-local cloudflared — reaches GitLab over loopback):
#   bash scripts/update-cf-tunnel-gitlab.sh 127.0.0.1
#
#   # Or via environment variable (useful in CI):
#   GITLAB_HOST_IP=127.0.0.1 bash scripts/update-cf-tunnel-gitlab.sh
#
#   # Legacy Hetzner CP (K3s-hosted cloudflared — pod cannot use localhost):
#   bash scripts/update-cf-tunnel-gitlab.sh 178.156.233.12
#
# Arguments:
#   $1 — GitLab host IP (positional, optional if GITLAB_HOST_IP env var is set)
#        Defaults to 127.0.0.1 (correct for host-local cloudflared on origin)
#
# Requires:
#   - CLOUDFLARE_API_TOKEN in secrets vault (fetched via fetch-secret.sh)
#   - curl, jq installed
#
# Context:
#   For OVH origin: cloudflared runs as a systemd service ON the same box as
#   GitLab. It reaches GitLab at 127.0.0.1:80 and 127.0.0.1:5050 over loopback.
#   Do NOT use the public IP here — nginx is bound to 127.0.0.1 only (security).
#
#   For legacy Hetzner setup: cloudflared ran as a K3s pod and could not reach
#   host services via localhost (localhost = pod network namespace, not host).
#   The Hetzner node IP 178.156.233.12 was used instead. That deployment is
#   superseded by origin.
# =============================================================================
set -euo pipefail

TUNNEL_ID="9ddb756e-6655-4155-9630-9777a54fb5e4"
ACCOUNT_ID="57046d4890f574ed90c545f51acb67d8"
CF_API_BASE="https://api.cloudflare.com/client/v4"

# ---------------------------------------------------------------------------
# Resolve GITLAB_HOST_IP: positional arg > env var > default 127.0.0.1
# ---------------------------------------------------------------------------
if [ -n "${1:-}" ]; then
  GITLAB_HOST_IP="${1}"
elif [ -n "${GITLAB_HOST_IP:-}" ]; then
  : # already set via environment
else
  GITLAB_HOST_IP="127.0.0.1"
fi

if [ -z "${GITLAB_HOST_IP}" ]; then
  echo "ERROR: GITLAB_HOST_IP is empty."
  echo "Usage: $0 <host-ip>"
  echo "       or: GITLAB_HOST_IP=127.0.0.1 $0"
  exit 1
fi

GITLAB_PORT="80"
GITLAB_REGISTRY_PORT="5050"
GITLAB_URL="http://${GITLAB_HOST_IP}:${GITLAB_PORT}"
REGISTRY_URL="http://${GITLAB_HOST_IP}:${GITLAB_REGISTRY_PORT}"

echo "Target host IP: ${GITLAB_HOST_IP}"
echo "  GitLab URL : ${GITLAB_URL}"
echo "  Registry   : ${REGISTRY_URL}"
echo ""

# ---------------------------------------------------------------------------
# Fetch API token from secrets vault
# ---------------------------------------------------------------------------
echo "[1/4] Fetching Cloudflare API token from secrets vault..."
if [ ! -f "${HOME}/.claude/scripts/fetch-secret.sh" ]; then
  echo "ERROR: fetch-secret.sh not found at ~/.claude/scripts/fetch-secret.sh"
  echo "       Set CLOUDFLARE_API_TOKEN manually and re-run."
  exit 1
fi
CF_API_TOKEN="$(bash "${HOME}/.claude/scripts/fetch-secret.sh" CLOUDFLARE_API_TOKEN)"

if [ -z "${CF_API_TOKEN}" ]; then
  echo "ERROR: CLOUDFLARE_API_TOKEN is empty. Check vault access."
  exit 1
fi
echo "       Token fetched (${#CF_API_TOKEN} chars)."

# ---------------------------------------------------------------------------
# Build the ingress config JSON
# ---------------------------------------------------------------------------
echo "[2/4] Building tunnel ingress configuration..."
INGRESS_CONFIG=$(cat <<EOF
{
  "config": {
    "ingress": [
      {
        "hostname": "platform.helixstax.net",
        "service": "${GITLAB_URL}",
        "originRequest": {
          "noTLSVerify": false,
          "connectTimeout": 30
        }
      },
      {
        "hostname": "registry.platform.helixstax.net",
        "service": "${REGISTRY_URL}",
        "originRequest": {
          "noTLSVerify": false,
          "connectTimeout": 30
        }
      },
      {
        "service": "http_status:404"
      }
    ]
  }
}
EOF
)

echo "       Routing:"
echo "         platform.helixstax.net          -> ${GITLAB_URL}"
echo "         registry.platform.helixstax.net -> ${REGISTRY_URL}"
echo "         * (catch-all)                   -> http_status:404"

# ---------------------------------------------------------------------------
# PUT the configuration to Cloudflare API
# ---------------------------------------------------------------------------
echo "[3/4] Pushing configuration to Cloudflare API..."
RESPONSE=$(curl -sS \
  -X PUT \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/cfd_tunnel/${TUNNEL_ID}/configurations" \
  -H "Authorization: Bearer ${CF_API_TOKEN}" \
  -H "Content-Type: application/json" \
  -d "${INGRESS_CONFIG}")

SUCCESS=$(echo "${RESPONSE}" | jq -r '.success // false')
if [ "${SUCCESS}" != "true" ]; then
  echo "ERROR: Cloudflare API returned an error:"
  echo "${RESPONSE}" | jq .
  exit 1
fi

VERSION=$(echo "${RESPONSE}" | jq -r '.result.config.ingress | length')
echo "       Success. ${VERSION} ingress rules configured."

# ---------------------------------------------------------------------------
# Verify by reading back the config
# ---------------------------------------------------------------------------
echo "[4/4] Verifying tunnel configuration..."
VERIFY=$(curl -sS \
  -X GET \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/cfd_tunnel/${TUNNEL_ID}/configurations" \
  -H "Authorization: Bearer ${CF_API_TOKEN}")

echo "       Current tunnel ingress rules:"
echo "${VERIFY}" | jq -r '.result.config.ingress[] | "         \(.hostname // "*") -> \(.service)"'

echo ""
echo "Done. Cloudflare tunnel is now routing:"
echo "  https://platform.helixstax.net          -> ${GITLAB_URL}"
echo "  https://registry.platform.helixstax.net -> ${REGISTRY_URL}"
echo ""

if [ "${GITLAB_HOST_IP}" = "127.0.0.1" ]; then
  echo "NOTE: Host-local cloudflared on origin — config takes effect immediately."
  echo "      Restart cloudflared if needed: systemctl restart cloudflared"
else
  echo "NOTE: K3s-hosted cloudflared — pods pick up new remote config within ~30s."
  echo "      If they don't: kubectl rollout restart deployment/cloudflared -n cloudflared"
fi
