#!/bin/bash
set -x

MODEL=${MODEL:-"Parable-Qwen3-8B-Claude-Fable-5-GGUF-Q4_K_M.gguf"}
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

