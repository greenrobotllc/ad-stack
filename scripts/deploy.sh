#!/usr/bin/env bash
# Build and (re)start the stack, run migrations, warm caches. Safe to run repeatedly.
#   ./scripts/deploy.sh            # deploy what is checked out
#   ./scripts/deploy.sh --pull     # git pull both apps first
set -euo pipefail
cd "$(dirname "$0")/.."

[[ -f .env ]] || { echo "Copy .env.example to .env and fill it in first."; exit 1; }
for app in adserver adnetwork; do
  [[ -d ../$app ]] || { echo "Expected a checkout of $app at ../$app"; exit 1; }
  [[ -f ../$app/.env ]] || { echo "Create ../$app/.env from ../$app/.env.example first."; exit 1; }
  grep -qE '^APP_KEY=base64:' "../$app/.env" || { echo "../$app/.env has no APP_KEY; see ad-stack README."; exit 1; }
  if [[ "${1:-}" == "--pull" ]]; then git -C "../$app" pull --ff-only; fi
done

docker compose build --pull
docker compose up -d mysql redis
docker compose run --rm adnetwork php artisan migrate --force
docker compose run --rm adserver php artisan migrate --force
docker compose up -d --remove-orphans

for app in adnetwork adserver; do
  docker compose exec -T "$app" php artisan optimize
  docker compose exec -T "$app" php artisan storage:link || true
done
# Workers pick up new code.
docker compose exec -T adnetwork-worker php artisan queue:restart
docker compose exec -T adserver-worker php artisan queue:restart

docker compose ps
