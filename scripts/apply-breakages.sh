#!/usr/bin/env bash
# Apply 3 random Online Boutique breakages from a pool of 7.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAMESPACE="${NAMESPACE:-shopdemo}"
BROKEN_STATE_FILE="${ROOT}/.broken-state.md"
VERIFY_BROKEN_SCRIPT="${ROOT}/scripts/verify-broken.sh"

declare -a BREAKAGE_IDS=(
  "checkout_service_target_port"
  "checkout_service_selector_drift"
  "block_checkoutservice_ingress"
  "payment_service_target_port"
  "email_service_target_port"
  "block_payment_from_checkout"
  "email_service_selector_drift"
)

breakage_label() {
  case "$1" in
    checkout_service_target_port) echo "checkoutservice service targetPort misconfigured" ;;
    checkout_service_selector_drift) echo "checkoutservice service selector drift" ;;
    block_checkoutservice_ingress) echo "network policy blocks ingress to checkoutservice" ;;
    payment_service_target_port) echo "paymentservice service targetPort misconfigured" ;;
    email_service_target_port) echo "emailservice service targetPort misconfigured" ;;
    block_payment_from_checkout) echo "network policy blocks checkoutservice to paymentservice" ;;
    email_service_selector_drift) echo "emailservice service selector drift" ;;
  esac
}

breakage_detail() {
  case "$1" in
    checkout_service_target_port) echo "checkoutservice Service targetPort changed from 5050 to 5999; frontend checkout calls fail immediately while browsing still works." ;;
    checkout_service_selector_drift) echo "checkoutservice Service selector changed to a nonexistent label; frontend cannot find any checkoutservice endpoints." ;;
    block_checkoutservice_ingress) echo "NetworkPolicy denies all ingress to checkoutservice; storefront browsing still works but checkout requests fail." ;;
    payment_service_target_port) echo "paymentservice Service targetPort changed from 50051 to 50052; payment authorization fails during checkout." ;;
    email_service_target_port) echo "emailservice Service targetPort changed from 8080 to 8081; order confirmation step fails during checkout." ;;
    block_payment_from_checkout) echo "NetworkPolicy denies all ingress to paymentservice; checkout cannot reach payment processing." ;;
    email_service_selector_drift) echo "emailservice Service selector changed to a nonexistent label; checkout cannot deliver confirmation email." ;;
  esac
}

apply_checkout_service_target_port() {
  kubectl patch service checkoutservice -n "${NAMESPACE}" --type=json -p='[
    {"op":"replace","path":"/spec/ports/0/targetPort","value":5999}
  ]'
}

apply_checkout_service_selector_drift() {
  kubectl patch service checkoutservice -n "${NAMESPACE}" --type=json -p='[
    {"op":"replace","path":"/spec/selector/app","value":"checkoutservice-broken"}
  ]'
}

apply_block_checkoutservice_ingress() {
  kubectl apply -n "${NAMESPACE}" -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-to-checkoutservice
spec:
  podSelector:
    matchLabels:
      app: checkoutservice
  policyTypes:
  - Ingress
EOF
}

apply_payment_service_target_port() {
  kubectl patch service paymentservice -n "${NAMESPACE}" --type=json -p='[
    {"op":"replace","path":"/spec/ports/0/targetPort","value":50052}
  ]'
}

apply_email_service_target_port() {
  kubectl patch service emailservice -n "${NAMESPACE}" --type=json -p='[
    {"op":"replace","path":"/spec/ports/0/targetPort","value":8081}
  ]'
}

apply_block_payment_from_checkout() {
  kubectl apply -n "${NAMESPACE}" -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-to-paymentservice
spec:
  podSelector:
    matchLabels:
      app: paymentservice
  policyTypes:
  - Ingress
EOF
}

apply_email_service_selector_drift() {
  kubectl patch service emailservice -n "${NAMESPACE}" --type=json -p='[
    {"op":"replace","path":"/spec/selector/app","value":"emailservice-broken"}
  ]'
}

shuffle_ids() {
  local i j tmp
  for ((i=${#BREAKAGE_IDS[@]}-1; i>0; i--)); do
    j=$((RANDOM % (i + 1)))
    tmp="${BREAKAGE_IDS[i]}"
    BREAKAGE_IDS[i]="${BREAKAGE_IDS[j]}"
    BREAKAGE_IDS[j]="${tmp}"
  done
}

write_broken_state() {
  local rows="$1"
  cat > "${BROKEN_STATE_FILE}" <<EOF
# Broken state record (incident demo — do not show on camera)

**Applied:** $(date +%F)
**Count:** 3 breakages (selected randomly from 7 Online Boutique scenarios)

## Active breakages

| # | Breakage | What changed |
|---|----------|--------------|
${rows}

## Restore

\`\`\`bash
./RESET.sh
./RESET.sh --break
\`\`\`
EOF
}

echo "==> Applying production-style breakages..."
shuffle_ids
selected=("${BREAKAGE_IDS[@]:0:3}")
rows=""
counter=1

for breakage_id in "${selected[@]}"; do
  "apply_${breakage_id}"
  rows="${rows}| ${counter} | **$(breakage_label "${breakage_id}")** | $(breakage_detail "${breakage_id}") |\n"
  counter=$((counter + 1))
done

sleep 5
"${VERIFY_BROKEN_SCRIPT}"
write_broken_state "$(printf "%b" "${rows}")"
echo "==> Broken state applied."
echo "Access the storefront with:"
echo "  kubectl port-forward -n ${NAMESPACE} svc/frontend 8080:80"
