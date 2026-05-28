#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-shopdemo}"

echo "==> Verifying broken storefront behavior (homepage up, checkout down)..."
output="$(
  kubectl run curl-shopdemo-broken --rm -i --restart=Never -n "${NAMESPACE}" \
    --image=curlimages/curl:8.11.1 --command -- \
    sh -c '
      rm -f /tmp/shop.cookies
      home_code=$(curl -fsS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/home.html -w "%{http_code}" http://frontend/)
      product_code=$(curl -fsS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/product.html -w "%{http_code}" http://frontend/product/OLJCESPC7Z)
      add_code=$(curl -sS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/add.out -w "%{http_code}" -X POST -d "product_id=OLJCESPC7Z&quantity=1" http://frontend/cart)
      cart_code=$(curl -fsS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/cart.html -w "%{http_code}" http://frontend/cart)
      checkout_code=$(curl -sS -c /tmp/shop.cookies -b /tmp/shop.cookies -o /tmp/checkout.html -w "%{http_code}" -X POST \
        --data "email=someone@example.com&street_address=1600+Amphitheatre+Parkway&zip_code=94043&city=Mountain+View&state=CA&country=United+States&credit_card_number=4432801561520454&credit_card_expiration_month=1&credit_card_expiration_year=2027&credit_card_cvv=672" \
        http://frontend/cart/checkout || true)
      if grep -q "Your order is complete!" /tmp/checkout.html; then
        checkout_complete=yes
      else
        checkout_complete=no
      fi
      printf "HOME %s\nPRODUCT %s\nADD %s\nCART %s\nCHECKOUT %s\nCHECKOUT_COMPLETE %s\n" \
        "$home_code" "$product_code" "$add_code" "$cart_code" "$checkout_code" "$checkout_complete"
    '
)"

printf "%s\n" "${output}"

home_code="$(printf "%s\n" "${output}" | awk '/^HOME / {print $2}')"
product_code="$(printf "%s\n" "${output}" | awk '/^PRODUCT / {print $2}')"
add_code="$(printf "%s\n" "${output}" | awk '/^ADD / {print $2}')"
cart_code="$(printf "%s\n" "${output}" | awk '/^CART / {print $2}')"
checkout_code="$(printf "%s\n" "${output}" | awk '/^CHECKOUT / {print $2}')"
checkout_complete="$(printf "%s\n" "${output}" | awk '/^CHECKOUT_COMPLETE / {print $2}')"

if [[ "${home_code}" != "200" || "${product_code}" != "200" || "${cart_code}" != "200" ]]; then
  echo "Broken-state verification failed: storefront pages are not healthy enough for the demo." >&2
  exit 1
fi

if [[ "${add_code}" != "302" ]]; then
  echo "Broken-state verification failed: add-to-cart no longer behaves normally." >&2
  exit 1
fi

if [[ "${checkout_code}" == "200" && "${checkout_complete}" == "yes" ]]; then
  echo "Broken-state verification failed: checkout still completed successfully." >&2
  exit 1
fi

echo "Broken-state verification passed."
