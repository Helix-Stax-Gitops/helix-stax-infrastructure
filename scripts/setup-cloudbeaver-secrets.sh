#!/bin/bash
# setup-cloudbeaver-secrets.sh
# Creates the cloudbeaver-admin K8s secret from secrets-vault.helixstax.workers.dev
#
# Usage: bash scripts/setup-cloudbeaver-secrets.sh
#
# Prerequisites:
#   - cloudflared access login https://secrets-vault.helixstax.workers.dev (if JWT expired)
#   - kubectl access to the cluster (export KUBECONFIG or use k3s.yaml on CP)
#   - CLOUDBEAVER_ADMIN_PASSWORD must exist in secrets-vault

set -euo pipefail

NAMESPACE="tools"
SECRET_NAME="cloudbeaver-admin"
VAULT_URL="https://secrets-vault.helixstax.workers.dev"
VAULT_KEY="CLOUDBEAVER_ADMIN_PASSWORD"
ADMIN_USERNAME="cbadmin"

echo "[cloudbeaver-secrets] Fetching admin password from vault..."

# Fetch password from Cloudflare Secrets Vault
# The vault returns the secret value as plain text when authenticated via cloudflared access
CB_ADMIN_PASSWORD=$(curl -s --fail \
  -H "Accept: text/plain" \
  "${VAULT_URL}/secret/${VAULT_KEY}" 2>/dev/null)

if [ -z "${CB_ADMIN_PASSWORD}" ]; then
  echo "[ERROR] Failed to retrieve ${VAULT_KEY} from vault."
  echo "        Run: cloudflared access login ${VAULT_URL}"
  echo "        Then re-run this script."
  exit 1
fi

echo "[cloudbeaver-secrets] Creating namespace '${NAMESPACE}' if not exists..."
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

echo "[cloudbeaver-secrets] Creating/updating secret '${SECRET_NAME}' in namespace '${NAMESPACE}'..."
kubectl create secret generic "${SECRET_NAME}" \
  --namespace "${NAMESPACE}" \
  --from-literal=CB_ADMIN_NAME="${ADMIN_USERNAME}" \
  --from-literal=CB_ADMIN_PASSWORD="${CB_ADMIN_PASSWORD}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "[cloudbeaver-secrets] Secret '${SECRET_NAME}' applied."
echo ""
echo "Next steps:"
echo "  1. Run: helm upgrade --install cloudbeaver helm/cloudbeaver -n tools --create-namespace"
echo "  2. Wait for pod: kubectl rollout status deployment/cloudbeaver-cloudbeaver -n tools"
echo "  3. First login at https://cloudbeaver.helixstax.net with admin=${ADMIN_USERNAME}"
