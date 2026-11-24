#!/usr/bin/env bash
# Starts the ShopLite stack with plain Docker commands.
# Usage: TAG=1.0.0 ./scripts/up.sh

set -euo pipefail

# Harmless on Ubuntu; prevents Git Bash path conversion if run from Windows.
export MSYS_NO_PATHCONV=1

TAG="${TAG:-1.0.0}"
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER_NAME_OVERRIDE="${SERVER_NAME:-}"
FRONTEND_BIND="${FRONTEND_BIND:-0.0.0.0:80:80}"

cd "$ROOT"

if [[ ! -f .env ]]; then
  echo "ERROR: .env not found. Copy .env.example to .env first."
  exit 1
fi

# .env must contain simple KEY=value entries.
set -a
source <(tr -d '\r' < .env)
set +a

SERVER_NAME="${SERVER_NAME_OVERRIDE:-${SERVER_NAME:-shoplite.test}}"

wait_healthy() {
  local name="$1"
  local status="unknown"
  local deadline=$((SECONDS + 60))

  echo "Waiting for $name to be healthy..."

  while (( SECONDS < deadline )); do
    status="$(docker inspect --format '{{.State.Health.Status}}' "$name" 2>/dev/null || echo "missing")"

    if [[ "$status" == "healthy" ]]; then
      echo "$name is healthy."
      return 0
    fi

    sleep 2
  done

  echo "ERROR: $name did not become healthy within 60 seconds. Status: $status"
  docker logs --tail 20 "$name" || true
  exit 1
}

remove_container() {
  docker rm -f "$1" >/dev/null 2>&1 || true
}

start_backend() {
  local service="$1"

  remove_container "$service"

  docker run -d \
    --name "$service" \
    --restart unless-stopped \
    --network backend-net \
    --env-file "$ROOT/.env" \
    "shop-$service:$TAG" >/dev/null

  docker network connect --alias "$service" frontend-net "$service"
}

for service in frontend catalog inventory orders; do
  if ! docker image inspect "shop-$service:$TAG" >/dev/null 2>&1; then
    echo "ERROR: Image shop-$service:$TAG does not exist."
    exit 1
  fi
done

echo "Creating networks and volume if needed..."

docker network inspect frontend-net >/dev/null 2>&1 || \
  docker network create frontend-net >/dev/null

docker network inspect backend-net >/dev/null 2>&1 || \
  docker network create --internal backend-net >/dev/null

docker volume inspect pgdata >/dev/null 2>&1 || \
  docker volume create pgdata >/dev/null

echo "Starting PostgreSQL..."

remove_container postgres

docker run -d \
  --name postgres \
  --restart unless-stopped \
  --network backend-net \
  --env-file "$ROOT/.env" \
  --mount type=volume,src=pgdata,dst=/var/lib/postgresql/data \
  --mount type=bind,src="$ROOT/db/init.sql",dst=/docker-entrypoint-initdb.d/init.sql,readonly \
  --health-cmd='pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB"' \
  --health-interval=5s \
  --health-timeout=3s \
  --health-retries=10 \
  postgres:17-alpine >/dev/null

wait_healthy postgres

echo "Starting backends..."

start_backend catalog
start_backend inventory
start_backend orders

wait_healthy catalog
wait_healthy inventory
wait_healthy orders

echo "Starting frontend..."

remove_container frontend

docker run -d \
  --name frontend \
  --restart unless-stopped \
  --network frontend-net \
  -p "$FRONTEND_BIND" \
  -e "SERVER_NAME=$SERVER_NAME" \
  "shop-frontend:$TAG" >/dev/null

wait_healthy frontend

echo "All containers are healthy."
echo "Open http://$SERVER_NAME"
