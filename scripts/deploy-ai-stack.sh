#!/usr/bin/env bash
# deploy-ai-stack.sh — Deploy the AI stack on helix-stax-ai (forge)
#
# Deploys: Open WebUI, Flowise, SearXNG, Qdrant (in ai namespace)
# Updates: Cloudflare tunnel config with new routes
# Pulls:   Additional Ollama models (mistral:7b, nomic-embed-text, qwen2.5-coder:7b)
#
# Prerequisites:
#   - kubectl access to the cluster (run from CP node or with valid kubeconfig)
#   - CLOUDFLARE_API_TOKEN env var (or fetched via fetch-secret.sh)
#   - jq installed on CP node
#
# Usage (from CP node):
#   CLOUDFLARE_API_TOKEN=<token> bash deploy-ai-stack.sh
#   OR:
#   bash deploy-ai-stack.sh   # will call fetch-secret.sh for the token

set -euo pipefail

KUBECTL="sudo /usr/local/bin/k3s kubectl"
NAMESPACE="ai"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFESTS_DIR="${SCRIPT_DIR}/../k8s/ai"

# Cloudflare tunnel config
CF_TUNNEL_ID="9ddb756e-6655-4155-9630-9777a54fb5e4"
CF_ACCOUNT_ID="57046d4890f574ed90c545f51acb67d8"
CF_ZONE="helixstax.net"

log() { echo "[$(date '+%H:%M:%S')] $*"; }
die() { echo "[ERROR] $*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 0. Resolve Cloudflare API token
# ---------------------------------------------------------------------------
if [ -z "${CLOUDFLARE_API_TOKEN:-}" ]; then
  log "Fetching CLOUDFLARE_API_TOKEN from secrets vault..."
  CLOUDFLARE_API_TOKEN="$(bash ~/.claude/scripts/fetch-secret.sh CLOUDFLARE_API_TOKEN)"
fi

[ -n "$CLOUDFLARE_API_TOKEN" ] || die "CLOUDFLARE_API_TOKEN is empty after fetch attempt"

# ---------------------------------------------------------------------------
# 1. Create secrets (idempotent — skip if already exists)
# ---------------------------------------------------------------------------
log "Creating Open WebUI secret..."
if ! $KUBECTL get secret open-webui-secret -n "$NAMESPACE" &>/dev/null; then
  WEBUI_SECRET_KEY="$(openssl rand -hex 32)"
  $KUBECTL create secret generic open-webui-secret \
    --from-literal=secret-key="$WEBUI_SECRET_KEY" \
    -n "$NAMESPACE"
  log "  Created open-webui-secret"
else
  log "  open-webui-secret already exists — skipping"
fi

log "Creating Flowise secret..."
if ! $KUBECTL get secret flowise-secret -n "$NAMESPACE" &>/dev/null; then
  $KUBECTL create secret generic flowise-secret \
    --from-literal=username=admin \
    --from-literal=password=helixstax2026 \
    -n "$NAMESPACE"
  log "  Created flowise-secret"
else
  log "  flowise-secret already exists — skipping"
fi

log "Creating SearXNG secret..."
if ! $KUBECTL get secret searxng-secret -n "$NAMESPACE" &>/dev/null; then
  SEARXNG_SECRET="$(openssl rand -hex 32)"
  $KUBECTL create secret generic searxng-secret \
    --from-literal=secret-key="$SEARXNG_SECRET" \
    -n "$NAMESPACE"
  log "  Created searxng-secret"
else
  log "  searxng-secret already exists — skipping"
fi

# ---------------------------------------------------------------------------
# 2. Apply manifests
# ---------------------------------------------------------------------------
log "Applying AI stack manifests..."
$KUBECTL apply -f "${MANIFESTS_DIR}/open-webui.yaml"
$KUBECTL apply -f "${MANIFESTS_DIR}/flowise.yaml"
$KUBECTL apply -f "${MANIFESTS_DIR}/searxng.yaml"
$KUBECTL apply -f "${MANIFESTS_DIR}/qdrant.yaml"
log "Manifests applied."

# ---------------------------------------------------------------------------
# 3. Wait for pods to be Ready
# ---------------------------------------------------------------------------
log "Waiting for open-webui to be ready (up to 3 min)..."
$KUBECTL rollout status deployment/open-webui -n "$NAMESPACE" --timeout=180s

log "Waiting for flowise to be ready (up to 3 min)..."
$KUBECTL rollout status deployment/flowise -n "$NAMESPACE" --timeout=180s

log "Waiting for searxng to be ready (up to 2 min)..."
$KUBECTL rollout status deployment/searxng -n "$NAMESPACE" --timeout=120s

log "Waiting for qdrant to be ready (up to 2 min)..."
$KUBECTL rollout status deployment/qdrant -n "$NAMESPACE" --timeout=120s

# ---------------------------------------------------------------------------
# 4. Pull additional Ollama models
# ---------------------------------------------------------------------------
log "Pulling Ollama models (this may take 30-60 minutes depending on bandwidth)..."
OLLAMA_POD="$($KUBECTL get pod -n ai -l app=ollama -o jsonpath='{.items[0].metadata.name}')"

log "  Pulling mistral:7b (~4.1GB)..."
$KUBECTL exec -n ai "$OLLAMA_POD" -- ollama pull mistral:7b

log "  Pulling nomic-embed-text (~274MB)..."
$KUBECTL exec -n ai "$OLLAMA_POD" -- ollama pull nomic-embed-text

log "  Pulling qwen2.5-coder:7b (~4.7GB)..."
$KUBECTL exec -n ai "$OLLAMA_POD" -- ollama pull qwen2.5-coder:7b

log "  Model list after pulls:"
$KUBECTL exec -n ai "$OLLAMA_POD" -- ollama list

# ---------------------------------------------------------------------------
# 5. Update Cloudflare tunnel config
# ---------------------------------------------------------------------------
log "Updating Cloudflare tunnel config..."

# Resolve ClusterIP for the services (tunnel routes to ClusterIP:port)
OPEN_WEBUI_SVC="http://open-webui.ai.svc.cluster.local:8080"
FLOWISE_SVC="http://flowise.ai.svc.cluster.local:3000"

# Build new tunnel config
NEW_CONFIG=$(cat <<EOF
tunnel: helix-hub-tunnel
credentials-file: /etc/cloudflared/creds/credentials.json
metrics: 0.0.0.0:2000
no-autoupdate: true
ingress:
  - hostname: "platform.helixstax.net"
    service: http://gitlab-webservice-default.gitlab.svc.cluster.local:8080
  - hostname: "chat.helixstax.net"
    service: ${OPEN_WEBUI_SVC}
  - hostname: "flowise.helixstax.net"
    service: ${FLOWISE_SVC}
  - hostname: "n8n.helixstax.net"
    service: http://n8n.automation.svc.cluster.local:5678
  - service: http_status:404
EOF
)

# Patch the cloudflared ConfigMap
$KUBECTL patch configmap cloudflared-config -n cloudflared \
  --type merge \
  -p "{\"data\":{\"config.yaml\":$(echo "$NEW_CONFIG" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')}}"

log "Tunnel config updated."

# Add DNS CNAME records via CF API (idempotent — CF returns 200 even if record exists)
log "Ensuring Cloudflare DNS CNAME records for new routes..."

for HOSTNAME in "chat" "flowise" "n8n"; do
  log "  Checking DNS for ${HOSTNAME}.${CF_ZONE}..."
  # Check if record already exists
  EXISTING=$(curl -s -X GET \
    "https://api.cloudflare.com/client/v4/zones?name=${CF_ZONE}" \
    -H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
    -H "Content-Type: application/json")
  ZONE_ID=$(echo "$EXISTING" | python3 -c 'import json,sys; r=json.load(sys.stdin); print(r["result"][0]["id"])' 2>/dev/null || echo "")

  if [ -z "$ZONE_ID" ]; then
    log "  WARNING: Could not retrieve Zone ID for ${CF_ZONE} — skipping DNS creation for ${HOSTNAME}"
    continue
  fi

  # Check if record exists
  RECORD_CHECK=$(curl -s -X GET \
    "https://api.cloudflare.com/client/v4/zones/${ZONE_ID}/dns_records?name=${HOSTNAME}.${CF_ZONE}&type=CNAME" \
    -H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
    -H "Content-Type: application/json")
  RECORD_COUNT=$(echo "$RECORD_CHECK" | python3 -c 'import json,sys; r=json.load(sys.stdin); print(len(r.get("result",[])))' 2>/dev/null || echo "0")

  if [ "$RECORD_COUNT" -gt 0 ]; then
    log "  DNS record ${HOSTNAME}.${CF_ZONE} already exists — skipping"
  else
    curl -s -X POST \
      "https://api.cloudflare.com/client/v4/zones/${ZONE_ID}/dns_records" \
      -H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
      -H "Content-Type: application/json" \
      --data "{\"type\":\"CNAME\",\"name\":\"${HOSTNAME}\",\"content\":\"${CF_TUNNEL_ID}.cfargotunnel.com\",\"ttl\":1,\"proxied\":true}" \
      | python3 -c 'import json,sys; r=json.load(sys.stdin); print("  DNS created:", r.get("success"), r.get("errors",""))' 2>/dev/null
  fi
done

# Restart cloudflared to pick up new config
log "Restarting cloudflared to apply tunnel config..."
$KUBECTL rollout restart deployment/cloudflared -n cloudflared
$KUBECTL rollout status deployment/cloudflared -n cloudflared --timeout=60s

# ---------------------------------------------------------------------------
# 6. Resource check
# ---------------------------------------------------------------------------
log ""
log "=== RESOURCE CHECK ==="
$KUBECTL top nodes 2>/dev/null || log "  (metrics-server not ready — try again in a moment)"
log ""
$KUBECTL top pods -n ai 2>/dev/null || log "  (metrics not yet available for ai namespace)"
log ""

# ---------------------------------------------------------------------------
# 7. Summary
# ---------------------------------------------------------------------------
log ""
log "=== DEPLOYMENT COMPLETE ==="
log ""
log "Services deployed in namespace: ${NAMESPACE}"
$KUBECTL get pods,svc -n "$NAMESPACE"
log ""
log "Access URLs:"
log "  Open WebUI  : https://chat.helixstax.net   (via CF tunnel)"
log "  Flowise     : https://flowise.helixstax.net (via CF tunnel)"
log "  n8n         : https://n8n.helixstax.net     (via CF tunnel)"
log "  SearXNG     : http://searxng.ai.svc.cluster.local:8080  (internal only)"
log "  Qdrant REST : http://qdrant.ai.svc.cluster.local:6333   (internal only)"
log "  Qdrant gRPC : qdrant.ai.svc.cluster.local:6334          (internal only)"
log ""
log "NodePort fallback (direct to forge 138.201.131.157):"
log "  Open WebUI  : http://138.201.131.157:31080"
log "  Flowise     : http://138.201.131.157:31300"
