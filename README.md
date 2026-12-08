# DgxSparkOverview

Run **Qwen3.8 Flash Next FP4** with **vLLM** and **Docker** on an **NVIDIA DGX Spark**, exposed as an OpenAI compatible API.

This repository holds the scripts used in the article "Rodando um LLM local na DGX Spark: do primeiro boot a uma API com vLLM, parte 1". They pull a community ARM64 vLLM image, start the `nvidia/Qwen3.8-Flash-Next-FP4-Local` model in a container and validate the API with curl: health, model list, chat and tool calling. Everything runs on the DGX Spark itself.

## What's inside

* `MyModels/Qwen3.8-Flash-Next-FP4-Local/common.sh`: shared settings (image, model, port, bind address, memory limits). Every value can be overridden per run with an environment variable.
* `MyModels/Qwen3.8-Flash-Next-FP4-Local/install.sh`: first time only, creates the cache folders and pulls the Docker image.
* `MyModels/Qwen3.8-Flash-Next-FP4-Local/start.sh`: starts the vLLM container in the background (`docker run` options first, then `vllm serve` options).
* `MyModels/Qwen3.8-Flash-Next-FP4-Local/stop.sh`: stops and removes the container, keeping weights and caches on disk.
* `MyModels/Qwen3.8-Flash-Next-FP4-Local/status.sh`: shows container state, API health, unified memory and the KV cache lines of the log.
* `MyModels/Qwen3.8-Flash-Next-FP4-Local/test.sh`: runs four curl checks, health, models, chat and a tool call.

## Prerequisites

* NVIDIA DGX Spark (GB10, 128 GB unified memory) with DGX OS, NVIDIA driver, CUDA and Docker preinstalled.
* Your user in the `docker` group (`sudo usermod -aG docker $USER`).
* About 102 GB of free disk for the model weights, plus space for the image and the compiled kernel caches.
* Internet access on the first start (Docker Hub and Hugging Face). No Hugging Face token is needed, the model is not gated.
* `curl` and `python3` on the DGX, both used by `status.sh` and `test.sh`.

## Run

Copy the folder to the DGX and run the scripts from the model directory.

```bash
scp -r MyModels <user>@spark-xxxx.local:~/
ssh <user>@spark-xxxx.local
cd ~/MyModels/Qwen3.8-Flash-Next-FP4-Local
./install.sh
./start.sh
./status.sh
./test.sh
```

The first start downloads about 102 GB and compiles kernels, which takes around 45 minutes depending on the link. Later starts reuse the caches and take a few minutes. `./status.sh` should report `health: 200` and the log line `Application startup complete`. `./test.sh` prints `HTTP/1.1 200 OK`, the model id, a short chat reply and `finish_reason: tool_calls` for the tool call check.

Stop the server at any time with `./stop.sh`.

## Customizing

Override any setting from `common.sh` on the command line, changing one value at a time and running `./test.sh` afterwards.

```bash
GPU_MEM_UTIL=0.7 ./start.sh
MAX_MODEL_LEN=65536 ./start.sh
MAX_NUM_SEQS=8 ./start.sh
PORT=8001 ./start.sh
```

Available variables: `IMAGE`, `MODEL`, `NAME`, `PORT`, `BIND_HOST`, `GPU_MEM_UTIL`, `MAX_MODEL_LEN`, `MAX_NUM_SEQS`, `HF_CACHE_DIR` and `CACHE_DIR`.

The API has no authentication key. By default it listens only on `127.0.0.1`, so only the DGX Spark can reach it. To serve other machines on a trusted network, restart with the bind address opened and call it by the Spark name or IP.

```bash
./stop.sh
BIND_HOST=:: ./start.sh
```

```bash
curl -s http://<spark-host>:8000/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{
    "model": "nvidia/Qwen3.8-Flash-Next-FP4-Local",
    "messages": [{"role": "user", "content": "What is the capital of Brazil?"}],
    "max_tokens": 4096
  }'
```

The model reasons before answering, so keep `max_tokens` high. The thinking is returned in `reasoning` and the final answer in `content`.

## References

NVIDIA DGX Spark documentation: https://docs.nvidia.com/dgx/dgx-spark/  
Local AI Inference Recipes: https://nvidia.github.io/local-ai-inference-recipes/hardware/dgx-spark/index.html  
Model card: https://huggingface.co/nvidia/Qwen3.8-Flash-Next-FP4-Local  
vLLM documentation: https://docs.vllm.ai/en/latest/  
