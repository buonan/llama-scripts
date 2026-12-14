#!/bin/bash
set -euo pipefail
set -x

MODEL=${MODEL:-"qwen3.6-35b-a3b-mtp/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf"}

NGL=${NGL:-4}
CTX=${CTX:-24576}
THREADS=${THREADS:-12}
BATCH=${BATCH:-128}
UBATCH=${UBATCH:-64}
DRAFT=${DRAFT:-2}

exec ./llama.cpp/build/bin/llama-server \
    -m "./models/$MODEL" \
    --jinja \
    -c "$CTX" \
    -np 1 \
    --host 0.0.0.0 \
    --port 8080 \
    -ngl "$NGL" \
    --load-mode none \
    --flash-attn on \
    -b "$BATCH" \
    -ub "$UBATCH" \
    -ctk q4_0 \
    -ctv q4_0 \
    --context-shift \
    --keep 1 \
    -t "$THREADS" \
    --spec-type draft-mtp \
    --spec-draft-n-max "$DRAFT" \
    --n-predict 8192

