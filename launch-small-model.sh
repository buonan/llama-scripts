#!/usr/bin/env bash

MODEL="../models/llama-3.2-1b-instruct-q4_k_m.gguf"
LLAMA_SERVER="/home/brian/workspace/ai/llama/llama.cpp/build/bin/llama-server"
LLAMA_BIN_DIR="/home/brian/workspace/ai/llama/llama.cpp/build/bin"
export LD_LIBRARY_PATH="${LLAMA_BIN_DIR}:${LD_LIBRARY_PATH:-}"

CUDA_VISIBLE_DEVICES=0 \
./llama.cpp/build/bin/llama-server \
  -m "$MODEL" \
  --alias "local-model" \
  --host 0.0.0.0 \
  --port 8080 \
  -ngl 1 \
  -c 4096 \
  -t 6 \
  -b 128 \
  -ub 64 \
  --jinja \
  --n-predict 2048
