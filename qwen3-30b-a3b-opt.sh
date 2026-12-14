#!/bin/bash
set -euo pipefail
set -x

MODEL=${MODEL:-"Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf"}
CTX=${CTX:-24576}
THREADS=${THREADS:-8}
BATCH=${BATCH:-512}
UBATCH=${UBATCH:-256}

exec ./llama.cpp/build/bin/llama-server \
    -m "../../models/$MODEL" \
    -c "$CTX" \
    -np 1 \
    --host 0.0.0.0 \
    --port 8080 \
    -ngl 99 \
    -ot ".ffn_.*_exps.=CPU" \
    --flash-attn on \
    -b "$BATCH" \
    -ub "$UBATCH" \
    -ctk q8_0 \
    -ctv q8_0 \
    -t "$THREADS"

