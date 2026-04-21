#!/bin/bash
# update-cf-tunnel-cloudbeaver.sh
# Patches the cloudflared ConfigMap to add cloudbeaver.helixstax.net routing,
# then triggers a rollout restart of the cloudflared deployment.
#
# Usage: bash scripts/update-cf-tunnel-cloudbeaver.sh
#
# Prerequisites:
#   - kubectl access to the cluster (export KUBECONFIG first on CP)
#   - cloudflared namespace and deployment must exist
#
# This script is idempotent — safe to re-run. It uses kubectl patch with a
# strategic merge that inserts the cloudbeaver route before the catch-all.

set -euo pipefail

NAMESPACE="cloudflared"
CONFIGMAP_NAME="cloudflared-config"
CB_SERVICE="http://cloudbeaver.tools.svc.cluster.local:8978"
CB_HOSTNAME="cloudbeaver.helixstax.net"

echo "[cf-tunnel-cloudbeaver] Checking current config..."
CURRENT=$(kubectl get configmap "${CONFIGMAP_NAME}" -n "${NAMESPACE}" -o jsonpath='{.data.config\.yaml}')

# Idempotency check
if echo "${CURRENT}" | grep -q "${CB_HOSTNAME}"; then
  echo "[cf-tunnel-cloudbeaver] Route for ${CB_HOSTNAME} already present. No changes needed."
  exit 0
fi

echo "[cf-tunnel-cloudbeaver] Adding ${CB_HOSTNAME} -> ${CB_SERVICE} ..."

# Build updated config.yaml by inserting cloudbeaver route before the catch-all
UPDATED=$(echo "${CURRENT}" | python3 -c "
import sys
content = sys.stdin.read()
# Insert before the catch-all '- service: http_status:404'
new_route = '''      - hostname: \"${CB_HOSTNAME}\"
        service: ${CB_SERVICE}
'''
catchall_marker = '      - service: http_status:404'
if catchall_marker in content:
    content = content.replace(catchall_marker, new_route + catchall_marker)
print(content)
")

# Apply updated configmap
kubectl create configmap "${CONFIGMAP_NAME}" \
  -n "${NAMESPACE}" \
  --from-literal=config.yaml="${UPDATED}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "[cf-tunnel-cloudbeaver] ConfigMap updated. Restarting cloudflared pods..."
kubectl rollout restart deployment/cloudflared -n "${NAMESPACE}"
kubectl rollout status deployment/cloudflared -n "${NAMESPACE}" --timeout=60s

echo "[cf-tunnel-cloudbeaver] Done. Route active: ${CB_HOSTNAME} -> ${CB_SERVICE}"
echo ""
echo "Verify: curl -I https://${CB_HOSTNAME} (expect 200 or 302 login redirect)"
