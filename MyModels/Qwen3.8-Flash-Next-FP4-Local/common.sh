#!/usr/bin/env bash
# Shared settings. Override any value per run, e.g.: GPU_MEM_UTIL=0.7 ./start.sh
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

: "${IMAGE:=eugr/spark-vllm-b12x:nightly-20261015}"   # community ARM64 image with vLLM + kernels for the GB10
: "${MODEL:=nvidia/Qwen3.8-Flash-Next-FP4-Local}"     # FP4 checkpoint (~102 GB, not gated)
: "${NAME:=vllm-qwen38-flash-next}"                   # container name
: "${PORT:=8000}"
: "${BIND_HOST:=127.0.0.1}"          # 127.0.0.1 = only the DGX itself (safe: the API has no key). :: = whole LAN
: "${GPU_MEM_UTIL:=0.8}"             # fraction of the 128 GB unified memory vLLM may use
: "${MAX_MODEL_LEN:=262144}"         # longest conversation (prompt + answer), in tokens
: "${MAX_NUM_SEQS:=4}"               # requests processed at the same time
: "${HF_CACHE_DIR:=$DIR/hf-cache}"   # weights are downloaded here
: "${CACHE_DIR:=$DIR/cache}"         # compiled kernels, so later starts are fast

API="http://127.0.0.1:${PORT}"
