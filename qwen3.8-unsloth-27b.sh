#!/bin/bash
set -euo pipefail
set -x

MODEL=${MODEL:-"qwen3.8-27b/Qwen3.8-27B-UD-Q4_K_M.gguf"}
NGL=${NGL:-16}
CTX=${CTX:-16384}
THREADS=${THREADS:-12}
BATCH=${BATCH:-256}
UBATCH=${UBATCH:-128}

exec ./llama.cpp/build/bin/llama-server \
    -m "./models/$MODEL" \
    -c "$CTX" \
    -np 1 \
    --host 0.0.0.0 \
    --port 8080 \
    -ngl "$NGL" \
    --flash-attn on \
    -b "$BATCH" \
    -ub "$UBATCH" \
    -ctk q4_0 \
    -ctv q4_0 \
    -t "$THREADS" \
    --n-predict 8192

