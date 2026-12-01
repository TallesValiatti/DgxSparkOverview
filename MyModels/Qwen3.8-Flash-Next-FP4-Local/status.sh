#!/usr/bin/env bash
# Container state, API health, memory and the KV cache lines of the log.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

echo "== container"
docker ps -a --filter "name=^/${NAME}$" --format '{{.Names}}  {{.Status}}  {{.Image}}' | grep . || echo "does not exist"

echo "== API ($API)"
echo "health: $(curl -s -o /dev/null -m 5 -w '%{http_code}' "$API/health" || true)"

echo "== memory (unified)"
free -g | sed -n '1,2p'

echo "== log"
docker logs "$NAME" 2>&1 | grep -iE "KV cache|maximum concurrency|Application startup complete|ERROR|Traceback|out of memory" | tail -8 | cut -c1-260 || true
