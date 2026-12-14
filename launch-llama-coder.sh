#!/bin/bash
set -x

./llama.cpp/build/bin/llama-server  \
     -m "./models/Llama-3.2-3B-Instruct-Q4_K_M.gguf" \
     -c 20480 \
     -np 1 \
     --host 0.0.0.0 \
     --port 8080 \
     -ngl 16 \
     --load-mode none \
     --flash-attn on \
     --reasoning-budget 0 \
     --jinja \
     -b 512 \
     -ub 256 \
     -ctk q4_0 \
     -ctv q4_0 \
     -t 12

