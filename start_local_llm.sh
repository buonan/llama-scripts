#!/bin/bash
set -x

# 1. Fall back to the default model if no environment variable is provided
LLM="${LLM:-Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf}"
PORT="${PORT:-8080}"
NGL_VAL="${NGL_VAL:-99}"

echo "Loading model: $LLM"

# Convert filename to lowercase for robust pattern matching
LLM_LOWER=$(echo "$LLM" | tr '[:upper:]' '[:lower:]')

# Initialize variable defaults
CTX_VAL=16384
CACHE_TYPE="q8_0"
BATCH_VAL=512
UBATCH_VAL=256
EXTRA_ARGS=()

# 2. Dynamically determine hardware allocation based on model size for an 8GB RTX 4060
if [[ "$LLM_LOWER" == *"30b"* || "$LLM_LOWER" == *"32b"* || "$LLM_LOWER" == *"35b"* ]]; then
    NGL_VAL=99
    CTX_VAL=32768
    CACHE_TYPE="q8_0"
    BATCH_VAL=1024
    UBATCH_VAL=512
    EXTRA_ARGS+=(
        -ot 'blk[.](1[4-9]|[2-4][0-9])[.]ffn_.*_exps=CPU'
        --keep 1
        --fit off
        --slot-save-path /home/brian/.slot_cache
    )
    echo "Detected 30B/32B/35B MoE Model. Applying tensor overrides (-c $CTX_VAL) with $CACHE_TYPE KV cache and batch $BATCH_VAL/$UBATCH_VAL."
elif [[ "$LLM_LOWER" == *"12b"* || "$LLM_LOWER" == *"14b"* ]]; then
    NGL_VAL=41
    CTX_VAL=16384
    CACHE_TYPE="q8_0"
    echo "Detected 12B/14B Model. Setting partial VRAM offload (-ngl $NGL_VAL)."
elif [[ "$LLM_LOWER" == *"7b"* || "$LLM_LOWER" == *"8b"* ]]; then
    NGL_VAL=999
    CTX_VAL=32768
    CACHE_TYPE="q8_0"
    echo "Detected 7B/8B Model. Setting full offload (-ngl 999)."
else
    echo "Unknown model size. Defaulting to full GPU offload (-ngl 999)."
fi

# 3. Navigate to the llama.cpp execution directory
cd ~/workspace/ai/llama/llama.cpp/build/bin || exit 1

exec ./llama-server \
  -m "/home/brian/workspace/ai/models/$LLM" \
  -c $CTX_VAL \
  -np 1 \
  --context-shift \
  --host 0.0.0.0 \
  --port $PORT \
  -ngl $NGL_VAL \
  --load-mode none \
  --flash-attn on \
  --jinja \
  -b $BATCH_VAL \
  -ub $UBATCH_VAL \
  -ctk $CACHE_TYPE \
  -ctv $CACHE_TYPE \
  -t 8 \
  "${EXTRA_ARGS[@]}"

