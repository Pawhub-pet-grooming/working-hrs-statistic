#!/usr/bin/env bash
# Runs on the production EC2 box over SSH, piped in from the deploy job's
# checkout, so it always matches the commit being deployed.
set -euo pipefail

cd /opt/pawhub
git fetch origin main
git reset --hard origin/main

npm ci --omit=dev -w server

set -a
source /etc/pawhub/server.env
set +a
npm run migrate -w server

sudo systemctl restart pawhub

for i in $(seq 1 10); do
  sleep 1
  if curl -fsS "http://127.0.0.1:${PORT:-3000}/api/v1/health" >/dev/null; then
    echo "Deploy OK: $(git rev-parse --short HEAD)"
    exit 0
  fi
done

echo "Health check failed after restart" >&2
exit 1
