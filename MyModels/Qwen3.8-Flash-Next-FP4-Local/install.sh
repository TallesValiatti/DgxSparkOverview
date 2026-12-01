#!/usr/bin/env bash
# First time only: creates the folders and pulls the Docker image.
# The model itself (~102 GB) is downloaded by vLLM on the first ./start.sh.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

mkdir -p "$HF_CACHE_DIR" "$CACHE_DIR"/{vllm,flashinfer,triton,b12x}
echo "Pulling image: $IMAGE"
docker pull "$IMAGE"
echo "Done. Next: ./start.sh"
