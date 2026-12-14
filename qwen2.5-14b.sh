#!/bin/bash
set -x

# 1. Swap the model name to your 14B file
MODEL=${MODEL:-"Qwen2.5-14B-Instruct-Q4_K_M.gguf"}

# 2. Strict VRAM tuning parameters
NGL=18
CTX=3072

./llama.cpp/build/bin/llama-server \
     -m "./models/$MODEL" \
     -c $CTX \
     -np 1 \
     --host 0.0.0.0 \
     --port 8080 \
     -ngl $NGL \
     --flash-attn on \
     -b 512 \
     -ub 256 \
     -ctk q4_0 \
     -ctv q4_0 \
     -t 8

