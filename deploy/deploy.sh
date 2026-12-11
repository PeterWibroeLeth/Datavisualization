#!/usr/bin/env bash
# Pull the latest main and rebuild the dashboard. Run on the VPS, either by hand
# or by the GitHub Action (the deploy SSH key is locked to this script).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_DIR"

echo "==> Fetching latest main"
git fetch --quiet origin main
git reset --hard origin/main          # the VPS copy always mirrors GitHub; .env is untracked and kept

echo "==> Building and restarting containers"
cd deploy
docker compose up -d --build --remove-orphans
docker image prune -f >/dev/null      # drop old image layers so the disk doesn't fill up

echo "==> Health check"
for i in $(seq 1 30); do
  code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost/ || true)
  if [ "$code" = "200" ]; then echo "OK: dashboard answers 200 (commit $(git rev-parse --short HEAD))"; exit 0; fi
  sleep 2
done
echo "FAILED: dashboard did not answer 200 within 60 s (last code: $code)"
docker compose logs --tail 40 dashboard
exit 1
