#!/usr/bin/env bash
# Deploy the healthy Online Boutique stack into shopdemo.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAMESPACE="${NAMESPACE:-shopdemo}"
MANIFEST="${ROOT}/k8s/online-boutique/kubernetes-manifests.yaml"

echo "==> Applying namespace..."
kubectl apply -f "${ROOT}/k8s/namespace.yaml"

echo "==> Deploying Online Boutique from vendored upstream manifest..."
kubectl apply -n "${NAMESPACE}" -f "${MANIFEST}"

echo "==> Applying local stability overrides..."
kubectl scale deployment/loadgenerator -n "${NAMESPACE}" --replicas=0
kubectl patch deployment cartservice -n "${NAMESPACE}" --type=json -p='[
  {"op":"replace","path":"/spec/template/spec/containers/0/resources/requests/memory","value":"128Mi"},
  {"op":"replace","path":"/spec/template/spec/containers/0/resources/limits/memory","value":"256Mi"}
]'

echo "==> Waiting for app deployments..."
while IFS= read -r deployment; do
  kubectl rollout status -n "${NAMESPACE}" "${deployment}" --timeout=240s
done < <(kubectl get deployments -n "${NAMESPACE}" -o name | sort)

echo ""
echo "Healthy deploy complete."
echo "Access the storefront with:"
echo "  kubectl port-forward -n ${NAMESPACE} svc/frontend 8080:80"
