#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-shopdemo}"

echo "==> Resources in ${NAMESPACE}:"
kubectl get all -n "${NAMESPACE}"

echo ""
echo "==> Pod readiness:"
kubectl get pods -n "${NAMESPACE}" -o wide

echo ""
echo "==> Curl frontend (in-cluster):"
kubectl run curl-shopdemo --rm -i --restart=Never -n "${NAMESPACE}" \
  --image=curlimages/curl:8.11.1 --command -- \
  sh -c '
    rm -f /tmp/shop.cookies
    home_code=$(curl -fsS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/home.html -w "%{http_code}" http://frontend/)
    product_code=$(curl -fsS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/product.html -w "%{http_code}" http://frontend/product/OLJCESPC7Z)
    add_code=$(curl -sS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/add.out -w "%{http_code}" -X POST -d "product_id=OLJCESPC7Z&quantity=1" http://frontend/cart)
    cart_code=$(curl -fsS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/cart.html -w "%{http_code}" http://frontend/cart)
    currency_code=$(curl -sS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/currency.out -w "%{http_code}" -X POST -d "currency_code=EUR" http://frontend/setCurrency)
    printf "HOME %s\nPRODUCT %s\nADD %s\nCART %s\nCURRENCY %s\n" "$home_code" "$product_code" "$add_code" "$cart_code" "$currency_code"
  '

echo ""
echo "==> Access locally:"
echo "kubectl port-forward -n ${NAMESPACE} svc/frontend 8080:80"
echo "Open http://localhost:8080"
