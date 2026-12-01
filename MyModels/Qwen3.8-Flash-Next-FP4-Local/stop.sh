#!/usr/bin/env bash
# Stops and removes the container. Weights and caches stay on disk.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

if docker ps -a --format '{{.Names}}' | grep -qx "$NAME"; then
  docker stop "$NAME" >/dev/null && docker rm "$NAME" >/dev/null
  echo "Container $NAME stopped and removed."
else
  echo "Container $NAME does not exist."
fi
