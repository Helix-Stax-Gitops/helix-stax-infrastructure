#!/usr/bin/env bash
# =============================================================================
# add-cf-tunnel-chat.sh
# Adds or updates the chat.helixstax.net route in the Cloudflare tunnel config.
#
# Routes chat.helixstax.net to the helix-chat K8s service (Open WebUI) deployed
# via Helm in the ai-agents namespace on the helix-stax-ai (forge) node.
#
# Service: helix-chat.ai-agents.svc.cluster.local:80
#
# Strategy: GET current ingress config → upsert the chat route → PUT full config.
# This preserves all other existing routes rather than replacing them wholesale.
#
# Usage:
#   bash scripts/add-cf-tunnel-chat.sh
#
# Requires:
#   - CLOUDFLARE_API_TOKEN in secrets vault (fetched via fetch-secret.sh)
#   - curl, jq installed locally
#   - cloudflared JWT active (run: cloudflared access login https://secrets-vault.helixstax.workers.dev)
# =============================================================================
set -euo pipefail

TUNNEL_ID="9ddb756e-6655-4155-9630-9777a54fb5e4"
ACCOUNT_ID="57046d4890f574ed90c545f51acb67d8"
ZONE_ID="5a66e66839972aa4bb7f2f62c18cdf84"   # helixstax.net
CF_API_BASE="https://api.cloudflare.com/client/v4"

CHAT_HOSTNAME="chat.helixstax.net"
CHAT_SERVICE="http://helix-chat.ai-agents.svc.cluster.local:80"
TUNNEL_CNAME_TARGET="${TUNNEL_ID}.cfargotunnel.com"

# ---------------------------------------------------------------------------
# Fetch API token from secrets vault
# ---------------------------------------------------------------------------
echo "[1/5] Fetching Cloudflare API token from secrets vault..."
if [ ! -f "${HOME}/.claude/scripts/fetch-secret.sh" ]; then
  echo "ERROR: fetch-secret.sh not found at ~/.claude/scripts/fetch-secret.sh"
  echo "       Set CLOUDFLARE_API_TOKEN manually and re-run."
  exit 1
fi
CF_API_TOKEN="$(bash "${HOME}/.claude/scripts/fetch-secret.sh" CLOUDFLARE_API_TOKEN)"

if [ -z "${CF_API_TOKEN}" ]; then
  echo "ERROR: CLOUDFLARE_API_TOKEN is empty. Check vault access."
  echo "       Refresh JWT: cloudflared access login https://secrets-vault.helixstax.workers.dev"
  exit 1
fi
echo "       Token fetched (${#CF_API_TOKEN} chars)."

# ---------------------------------------------------------------------------
# GET current tunnel configuration (preserve existing routes)
# ---------------------------------------------------------------------------
echo "[2/5] Fetching current tunnel ingress configuration..."
CURRENT_CONFIG=$(curl -sS \
  -X GET \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/cfd_tunnel/${TUNNEL_ID}/configurations" \
  -H "Authorization: Bearer ${CF_API_TOKEN}")

CURRENT_SUCCESS=$(echo "${CURRENT_CONFIG}" | jq -r '.success // false')
if [ "${CURRENT_SUCCESS}" != "true" ]; then
  echo "ERROR: Failed to fetch current tunnel config:"
  echo "${CURRENT_CONFIG}" | jq .
  exit 1
fi

echo "       Current ingress rules:"
echo "${CURRENT_CONFIG}" | jq -r '.result.config.ingress[] | "         \(.hostname // "*") -> \(.service)"'

# ---------------------------------------------------------------------------
# Upsert the chat route: remove any existing chat entry, insert before catch-all
# ---------------------------------------------------------------------------
echo "[3/5] Building updated ingress configuration..."

# Remove existing chat.helixstax.net entry (if present) and the catch-all,
# add the new chat entry, then re-add the catch-all at the end.
UPDATED_INGRESS=$(echo "${CURRENT_CONFIG}" | jq --arg hostname "${CHAT_HOSTNAME}" --arg service "${CHAT_SERVICE}" '
  .result.config.ingress
  | map(select(.hostname != $hostname and .hostname != null))
  + [{"hostname": $hostname, "service": $service, "originRequest": {"noTLSVerify": false, "connectTimeout": 30}}]
  + [{"service": "http_status:404"}]
')

echo "       Updated ingress rules:"
echo "${UPDATED_INGRESS}" | jq -r '.[] | "         \(.hostname // "*") -> \(.service)"'

# ---------------------------------------------------------------------------
# PUT the updated configuration to Cloudflare API
# ---------------------------------------------------------------------------
echo "[4/5] Pushing updated configuration to Cloudflare API..."
PUT_PAYLOAD=$(jq -n --argjson ingress "${UPDATED_INGRESS}" '{"config": {"ingress": $ingress}}')

RESPONSE=$(curl -sS \
  -X PUT \
  "${CF_API_BASE}/accounts/${ACCOUNT_ID}/cfd_tunnel/${TUNNEL_ID}/configurations" \
  -H "Authorization: Bearer ${CF_API_TOKEN}" \
  -H "Content-Type: application/json" \
  -d "${PUT_PAYLOAD}")

SUCCESS=$(echo "${RESPONSE}" | jq -r '.success // false')
if [ "${SUCCESS}" != "true" ]; then
  echo "ERROR: Cloudflare API returned an error:"
  echo "${RESPONSE}" | jq .
  exit 1
fi

RULE_COUNT=$(echo "${RESPONSE}" | jq -r '.result.config.ingress | length')
echo "       Success. ${RULE_COUNT} ingress rules now active."

# ---------------------------------------------------------------------------
# Check DNS CNAME — create if missing
# ---------------------------------------------------------------------------
echo "[5/5] Checking DNS CNAME for ${CHAT_HOSTNAME}..."

DNS_RESPONSE=$(curl -sS \
  -X GET \
  "${CF_API_BASE}/zones/${ZONE_ID}/dns_records?type=CNAME&name=${CHAT_HOSTNAME}" \
  -H "Authorization: Bearer ${CF_API_TOKEN}")

RECORD_COUNT=$(echo "${DNS_RESPONSE}" | jq -r '.result | length')

if [ "${RECORD_COUNT}" -gt "0" ]; then
  EXISTING_CONTENT=$(echo "${DNS_RESPONSE}" | jq -r '.result[0].content')
  echo "       CNAME already exists: ${CHAT_HOSTNAME} -> ${EXISTING_CONTENT}"
  if [ "${EXISTING_CONTENT}" != "${TUNNEL_CNAME_TARGET}" ]; then
    echo "WARNING: Existing CNAME points to ${EXISTING_CONTENT}"
    echo "         Expected: ${TUNNEL_CNAME_TARGET}"
    echo "         Updating CNAME to correct target..."
    RECORD_ID=$(echo "${DNS_RESPONSE}" | jq -r '.result[0].id')
    UPDATE_DNS=$(curl -sS \
      -X PATCH \
      "${CF_API_BASE}/zones/${ZONE_ID}/dns_records/${RECORD_ID}" \
      -H "Authorization: Bearer ${CF_API_TOKEN}" \
      -H "Content-Type: application/json" \
      -d "{\"content\": \"${TUNNEL_CNAME_TARGET}\", \"proxied\": true}")
    DNS_SUCCESS=$(echo "${UPDATE_DNS}" | jq -r '.success // false')
    if [ "${DNS_SUCCESS}" != "true" ]; then
      echo "ERROR: Failed to update DNS record:"
      echo "${UPDATE_DNS}" | jq .
      exit 1
    fi
    echo "       CNAME updated to ${TUNNEL_CNAME_TARGET} (proxied)."
  else
    echo "       CNAME is correct. No update needed."
  fi
else
  echo "       CNAME not found. Creating ${CHAT_HOSTNAME} -> ${TUNNEL_CNAME_TARGET} (proxied)..."
  CREATE_DNS=$(curl -sS \
    -X POST \
    "${CF_API_BASE}/zones/${ZONE_ID}/dns_records" \
    -H "Authorization: Bearer ${CF_API_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "{\"type\": \"CNAME\", \"name\": \"${CHAT_HOSTNAME}\", \"content\": \"${TUNNEL_CNAME_TARGET}\", \"proxied\": true, \"comment\": \"Cloudflare tunnel - helix-chat (Open WebUI) in ai-agents namespace\"}")
  DNS_SUCCESS=$(echo "${CREATE_DNS}" | jq -r '.success // false')
  if [ "${DNS_SUCCESS}" != "true" ]; then
    echo "ERROR: Failed to create DNS record:"
    echo "${CREATE_DNS}" | jq .
    exit 1
  fi
  echo "       CNAME created successfully."
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
echo "Done. Cloudflare tunnel now routes:"
echo "  https://${CHAT_HOSTNAME} -> ${CHAT_SERVICE}"
echo ""
echo "DNS: ${CHAT_HOSTNAME} CNAME -> ${TUNNEL_CNAME_TARGET} (Cloudflare proxied)"
echo ""
echo "NOTE: cloudflared pods pick up new remote config within ~30 seconds."
echo "      If they don't, restart the deployment:"
echo "      kubectl rollout restart deployment/cloudflared -n cloudflared"
echo ""
echo "Verify end-to-end:"
echo "  curl -sI https://${CHAT_HOSTNAME} | head -5"
