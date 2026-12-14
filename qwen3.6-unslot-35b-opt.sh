
#!/bin/bash
set -euo pipefail
set -x

# ==========================================
# Model
# ==========================================
MODEL="${MODEL:-qwen3.6-35b-a3b-mtp/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf}"

# ==========================================
# Server
# ==========================================
PORT="${PORT:-8080}"
NGL="${NGL:-99}"
CTX="${CTX:-32768}"
THREADS="${THREADS:-8}"

# ==========================================
# CPU MoE placement
# ==========================================
N_CPU_MOE="${N_CPU_MOE:-32}"

# ==========================================
# Batch processing
# ==========================================
BATCH="${BATCH:-1024}"
UBATCH="${UBATCH:-512}"

# ==========================================
# KV cache
# ==========================================
CACHE_K="${CACHE_K:-q8_0}"
CACHE_V="${CACHE_V:-q8_0}"

# ==========================================
# MTP speculative decoding
# ==========================================
DRAFT="${DRAFT:-2}"

# ==========================================
# Slot cache
# ==========================================
SLOT_PATH="${SLOT_PATH:-$HOME/.slot_cache}"
mkdir -p "$SLOT_PATH"

# ==========================================
# Launch llama.cpp
# ==========================================
exec ./llama.cpp/build/bin/llama-server \
    -m "./models/$MODEL" \
    --jinja \
    -c "$CTX" \
    -np 1 \
    --host 0.0.0.0 \
    --port "$PORT" \
    -ngl "$NGL" \
    --n-cpu-moe "$N_CPU_MOE" \
    --flash-attn on \
    -b "$BATCH" \
    -ub "$UBATCH" \
    -t "$THREADS" \
    --cache-type-k "$CACHE_K" \
    --cache-type-v "$CACHE_V" \
    --load-mode none \
    --context-shift \
    --keep 1 \
    --slot-save-path "$SLOT_PATH" \
    --spec-type draft-mtp \
    --spec-draft-n-max "$DRAFT" \
    --n-predict 8192

