#!/usr/bin/env bash
# Starts the vLLM server in the background.
# It is two commands glued together:
#   docker run [DOCKER OPTIONS] IMAGE vllm serve MODEL [VLLM OPTIONS]
#   - docker options (before the image) configure the container: GPU, folders, env vars
#   - vllm options (after the model) configure the server: memory, context, parsers
# Recipe: NVIDIA local-ai-inference-recipes / dgx-spark / vllm / fp4-local
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

if docker ps --format '{{.Names}}' | grep -qx "$NAME"; then
  echo "Already running ($NAME). Use ./status.sh"; exit 0
fi

mkdir -p "$HF_CACHE_DIR" "$CACHE_DIR"/{vllm,flashinfer,triton,b12x}
docker rm -f "$NAME" >/dev/null 2>&1 || true

docker_opts=(
  --name "$NAME"
  --gpus all                           # container can use the GB10 GPU
  --ipc host                           # shared memory between processes (GPU libraries need it)
  --network host                       # port 8000 in the container = port 8000 on the DGX
  --shm-size=16g
  --ulimit memlock=-1
  --ulimit stack=67108864
  --security-opt seccomp=unconfined    # the recipe uses io_uring for fast disk reads
  --security-opt apparmor=unconfined
  --entrypoint ""                      # we pass our own command (vllm serve)
  -v "$HF_CACHE_DIR:/root/.cache/huggingface"   # weights survive restarts
  -v "$CACHE_DIR/vllm:/root/.cache/vllm"
  -v "$CACHE_DIR/flashinfer:/root/.cache/flashinfer"
  -v "$CACHE_DIR/triton:/root/.triton"
  -v "$CACHE_DIR/b12x:/root/.cache/b12x"
  # Variables from the NVIDIA recipe (kernels for the GB10 chip, sm_121a, and fast loading)
  -e VLLM_PLE_TABLE_MEMORY=disk
  -e B12X_DISK_BACKEND=io_uring
  -e CUTE_DSL_ARCH=sm_121a
  -e SAFETENSORS_FAST_GPU=1
  -e VLLM_WORKER_MULTIPROC_METHOD=spawn
  -e VLLM_SSM_CONV_STATE_LAYOUT=DS
  -e VLLM_USE_AOT_COMPILE=1
  -e VLLM_USE_MEGA_AOT_ARTIFACT=1
  -e VLLM_USE_V2_MODEL_RUNNER=1
  -e B12X_POLICY_MODE=auto
  -e VLLM_MXFP8_LM_HEAD=1
  -e VLLM_B12X_MOE_FP4_LAYER_MAX_INPUT_SCALE=w13
  -e VLLM_B12X_MOE_FP4_FORCE_A16=1
  -e B12X_W4A16_A4_PREFILL=1
)

vllm_opts=(
  --host "$BIND_HOST"
  --port "$PORT"
  --tensor-parallel-size 1
  --pipeline-parallel-size 1
  --mamba-cache-mode align
  --enable-prefix-caching              # reuse the KV cache of repeated prompt beginnings
  --enable-chunked-prefill             # long prompts are read in chunks
  --dtype bfloat16
  --kv-cache-dtype fp8                 # KV cache in 8 bits: about half the memory
  --quantization modelopt_mixed        # how to read the FP4 weights
  --block-size 16
  --load-format b12x
  --max-model-len "$MAX_MODEL_LEN"
  --max-num-seqs "$MAX_NUM_SEQS"
  --max-num-batched-tokens 4096
  --speculative-config '{"method":"mtp","num_speculative_tokens":4}'   # guess 4 tokens ahead, verify at once
  --gdn-decode-kernel b12x
  --linear-backend b12x
  --moe-backend b12x
  --no-enable-flashinfer-autotune
  --mm-encoder-tp-mode data
  --reasoning-parser qwen3             # thinking goes to `reasoning`, the answer to `content`
  --tool-call-parser qwen3_xml         # Qwen3 XML tool calls -> OpenAI `tool_calls`
  --enable-auto-tool-choice
  --compilation-config '{"pass_config":{"fuse_act_quant":true}}'
  --gpu-memory-utilization "$GPU_MEM_UTIL"
  --language-model-only                # no vision: frees memory
)

docker run -d "${docker_opts[@]}" "$IMAGE" vllm serve "$MODEL" "${vllm_opts[@]}" >/dev/null

echo "Container $NAME started (first start downloads ~102 GB and compiles kernels: ~45 min)."
echo "Follow: docker logs -f $NAME   |   State: ./status.sh   |   When ready: ./test.sh"
