#!/usr/bin/env bash
# Create the Kind demo-cluster if it does not already exist.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLUSTER_NAME="${CLUSTER_NAME:-demo-cluster}"

if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  echo "Kind cluster '${CLUSTER_NAME}' already exists."
  kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null
  exit 0
fi

echo "==> Creating Kind cluster '${CLUSTER_NAME}'..."
kind create cluster --name "${CLUSTER_NAME}" --config "${ROOT}/kind/cluster-config.yaml"
kubectl cluster-info --context "kind-${CLUSTER_NAME}"
