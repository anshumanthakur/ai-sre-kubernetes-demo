#!/usr/bin/env bash
# Idempotent reset: delete and recreate demo-cluster, deploy healthy Online Boutique.
# Usage:
#   ./RESET.sh           # healthy cluster only
#   ./RESET.sh --break   # healthy deploy, then apply incident breakages
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
CLUSTER_NAME="${CLUSTER_NAME:-demo-cluster}"
APPLY_BREAK="${1:-}"
BROKEN_STATE_FILE="${ROOT}/.broken-state.md"

rm -f "${BROKEN_STATE_FILE}"

if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  echo "==> Deleting existing Kind cluster '${CLUSTER_NAME}'..."
  kind delete cluster --name "${CLUSTER_NAME}"
fi

"${ROOT}/scripts/create-cluster.sh"
"${ROOT}/scripts/deploy-healthy.sh"

if [[ "${APPLY_BREAK}" == "--break" ]]; then
  "${ROOT}/scripts/apply-breakages.sh"
  echo ""
  echo "==> Broken demo state:"
  kubectl get pods -n shopdemo
  echo ""
  echo "RESET complete — cluster is in BROKEN demo state."
else
  "${ROOT}/scripts/verify-healthy.sh"
  echo ""
  echo "RESET complete — cluster is healthy."
fi
