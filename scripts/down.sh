#!/usr/bin/env bash
# Stops and removes the ShopLite containers and Docker networks.
# Usage:
#   ./scripts/down.sh
#   ./scripts/down.sh --purge

set -Eeuo pipefail

export MSYS_NO_PATHCONV=1

purge=false

case "${1:-}" in
  "")
    ;;
  --purge)
    purge=true
    ;;
  *)
    echo "Usage: $0 [--purge]" >&2
    exit 1
    ;;
esac

if (( $# > 1 )); then
  echo "Usage: $0 [--purge]" >&2
  exit 1
fi

containers=(frontend orders inventory catalog postgres)
networks=(frontend-net backend-net)

echo "Removing ShopLite containers..."

for container in "${containers[@]}"; do
  if docker container inspect "$container" >/dev/null 2>&1; then
    docker rm -f "$container" >/dev/null
    echo "Removed container: $container"
  fi
done

echo "Removing ShopLite networks..."

for network in "${networks[@]}"; do
  if docker network inspect "$network" >/dev/null 2>&1; then
    docker network rm "$network" >/dev/null
    echo "Removed network: $network"
  fi
done

if [[ "$purge" == true ]]; then
  if docker volume inspect pgdata >/dev/null 2>&1; then
    docker volume rm pgdata >/dev/null
    echo "Removed volume: pgdata"
  fi

  echo "Cleanup complete: containers, networks, and pgdata were removed."
else
  echo "Cleanup complete: containers and networks were removed; pgdata was kept."
fi
