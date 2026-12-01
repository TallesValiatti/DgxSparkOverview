# DgxSparkOverview

Scripts to run `nvidia/Qwen3.8-Flash-Next-FP4-Local` with vLLM (Docker) on an NVIDIA DGX Spark.

```
MyModels/Qwen3.8-Flash-Next-FP4-Local/
  common.sh   shared settings (override per run: GPU_MEM_UTIL=0.7 ./start.sh)
  install.sh  first time only: folders + Docker image
  start.sh    starts the vLLM container (API on 127.0.0.1:8000)
  stop.sh     stops and removes the container
  status.sh   container, health, memory, KV cache
  test.sh     curl tests: health, models, chat, tool call
```

## Usage (on the DGX)

```bash
cd MyModels/Qwen3.8-Flash-Next-FP4-Local
./install.sh
./start.sh      # first start downloads ~102 GB and takes ~45 min
./status.sh
./test.sh
```

The API has no key, so it listens only on `127.0.0.1` by default. Use `BIND_HOST=:: ./start.sh` to open it to the LAN.
