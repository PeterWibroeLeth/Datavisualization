#!/usr/bin/env bash
# Pull the latest main and rebuild the dashboard. Run on the VPS, either by hand
# or by the GitHub Action (the deploy SSH key is locked to this script).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_DIR"

if [ "${1:-}" != "--updated" ]; then
  echo "==> Fetching latest main"
  git fetch --quiet origin main
  git reset --hard origin/main        # the VPS copy always mirrors GitHub; .env is untracked and kept
  # Start again with the script just pulled: bash keeps reading the old file
  # otherwise, so a change to this script would only take effect one deploy later.
  exec "$REPO_DIR/deploy/deploy.sh" --updated
fi

cd deploy

# HTTPS needs a hostname: Let's Encrypt does not issue certificates for a bare IP.
# If .env has no DOMAIN, use the name the VPS provider gives the server's IP
# (its reverse DNS, e.g. vps-1234.provider-cloud.one), provided that name also
# resolves back to this IP. Otherwise stop and ask for DOMAIN to be set by hand.
if ! grep -qs '^DOMAIN=.' .env; then
  ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i=1;i<NF;i++) if ($i=="src") print $(i+1)}')
  name=$(getent hosts "$ip" | awk '{print $2}' | head -n 1)
  if [[ "$name" == *.* ]] && getent ahostsv4 "$name" | awk '{print $1}' | grep -qx "$ip"; then
    echo "DOMAIN=$name" >> .env
    echo "==> No DOMAIN set; using $name (saved in deploy/.env)"
  else
    echo "FAILED: no DOMAIN in deploy/.env, and no usable hostname for IP '${ip}' (got '${name}')."
    echo "Set it by hand: echo 'DOMAIN=your.domain' >> $PWD/.env"
    exit 1
  fi
fi
DOMAIN=$(grep '^DOMAIN=' .env | tail -n 1 | cut -d= -f2-)

echo "==> Building and restarting containers"
docker compose up -d --build --remove-orphans
docker image prune -f >/dev/null      # drop old image layers so the disk doesn't fill up

# Checks the real HTTPS path through Caddy (certificate included), not just the app.
# The first run waits for Let's Encrypt to issue the certificate, hence 90 s.
echo "==> Health check: https://$DOMAIN/"
for i in $(seq 1 45); do
  code=$(curl -s -o /dev/null -w '%{http_code}' --resolve "$DOMAIN:443:127.0.0.1" "https://$DOMAIN/" || true)
  if [ "$code" = "200" ]; then echo "OK: https://$DOMAIN/ answers 200 (commit $(git rev-parse --short HEAD))"; exit 0; fi
  sleep 2
done
echo "FAILED: https://$DOMAIN/ did not answer 200 within 90 s (last code: $code)"
echo "If the certificate failed: are ports 80 and 443 open in the firewall?"
docker compose logs --tail 40 caddy dashboard
exit 1
