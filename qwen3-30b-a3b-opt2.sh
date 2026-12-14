#!/bin/bash
set -euo pipefail
set -x
export LD_LIBRARY_PATH=~/workspace/ai/llama/llama.cpp/build/bin/

MODEL=${MODEL:-"Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf"}
NGL=${NGL:-99}
CTX=${CTX:-24576}
THREADS=${THREADS:-8}
BATCH=${BATCH:-512}
UBATCH=${UBATCH:-256}

exec ./llama.cpp/build/bin/llama-server \
    -m "/home/brian/workspace/ai/models/$MODEL" \
    --jinja \
    -c "$CTX" \
    -np 1 \
    --host 0.0.0.0 \
    --port 8080 \
    -ngl "$NGL" \
    --load-mode none \
    -ot "blk[.](1[4-9]|[2-4][0-9])[.]ffn_.*_exps=CPU" \
    --flash-attn on \
    -b "$BATCH" \
    -ub "$UBATCH" \
    -ctk q8_0 \
    -ctv q8_0 \
    --context-shift \
    --keep 1 \
    -t "$THREADS" \
    --slot-save-path ~/.slot_cache 

