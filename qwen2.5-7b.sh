#!/bin/bash
set -x

MODEL=${MODEL:-"qwen2.5-coder-7b-instruct-q4_k_m.gguf"}
NGL=${NGL:-99}
CTX=${CTX:-16384}

./llama.cpp/build/bin/llama-server  \
     -m "./models/$MODEL" \
     -c $CTX \
     -np 1 \
     --host 0.0.0.0 \
     --port 8080 \
     -ngl $NGL \
     --load-mode mmap \
     --flash-attn on \
     -b 512 \
     -ub 256 \
     -t 8 

