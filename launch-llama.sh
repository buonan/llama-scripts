#!/bin/bash
# This script serves as the unified launcher for llama.cpp models.
# It detects the model type and configures GPU layers, context size, batch sizes, etc.
# Environment variables accepted:
#   LLM   : Model filename (default: Qwen3.6-35B-A3B-UD-Q4_K_M.gguf)
#   PORT  : Server port (default: 8080)
#   NGL_VAL or NGL : Number of GPU layers to keep on the GPU
#   THREADS : Number of CPU threads for llama.cpp (default: 12)
#   N_CPU_MOE : Number of CPU MoE experts (default: 0)
#   EXTRA_ARGS : Additional arguments to pass to llama-server

set -euo pipefail

# Default values
LLM="${LLM:-Qwen3.6-35B-A3B-UD-Q4_K_M.gguf}"
PORT="${PORT:-8080}"
NGL_VAL="${NGL_VAL:-${NGL:-12}}"
THREADS=${THREADS:-12}
N_CPU_MOE=${N_CPU_MOE:-0}

# Convert model name to lowercase for easier pattern matching
LLM_LOWER=$(echo "$LLM" | tr '[:upper:]' '[:lower:]')

# Default configuration variables
CTX_VAL=10000
FIT_VAL=8192
CACHE_TYPE="q8_0"
BATCH_VAL=2048
UBATCH_VAL=1024

# Detect model type and adjust settings
if [[ "$LLM_LOWER" == *"qwen3-coder-30b-a3b"* ]]; then
    echo "Detected Qwen3-Coder-30B-A3B (MoE)"
    CTX_VAL=16384
    CACHE_TYPE="q4_0"
    BATCH_VAL=512
    UBATCH_VAL=256
    THREADS=12
    N_CPU_MOE=0
elif [[ "$LLM_LOWER" == *"qwen2.5-coder-32b"* ]]; then
    echo "Detected Qwen2.5-Coder-32B (Dense)"
    CTX_VAL=8192
    CACHE_TYPE="q4_0"
    BATCH_VAL=512
    UBATCH_VAL=256
    THREADS=12
    N_CPU_MOE=0
elif [[ "$LLM_LOWER" == *"30b"* || "$LLM_LOWER" == *"32b"* || "$LLM_LOWER" == *"35b"* ]]; then
    echo "Detected generic 30B/32B/35B model"
    CTX_VAL=10000
    FIT_VAL=6144
    CACHE_TYPE="q4_0"
    BATCH_VAL=512
    UBATCH_VAL=256
    THREADS=12
    N_CPU_MOE=0
elif [[ "$LLM_LOWER" == *"12b"* || "$LLM_LOWER" == *"14b"* ]]; then
    echo "Detected 12B/14B model"
    if [[ "$NGL_VAL" == "12" ]]; then NGL_VAL=41; fi
    CTX_VAL=8192
    CACHE_TYPE="q4_0"
    BATCH_VAL=1024
    UBATCH_VAL=512
    THREADS=12
    N_CPU_MOE=0
elif [[ "$LLM_LOWER" == *"7b"* || "$LLM_LOWER" == *"8b"* ]]; then
    echo "Detected 7B/8B model"
    if [[ "$NGL_VAL" == "12" ]]; then NGL_VAL=999; fi
    CTX_VAL=8192
    CACHE_TYPE="q8_0"
    BATCH_VAL=1024
    UBATCH_VAL=512
    THREADS=12
    N_CPU_MOE=0
else
    echo "Unknown model size. Using defaults."
fi

# Display final configuration
printf "\n===== Launch Configuration =====\n"
printf "Model:        %s\n" "$LLM"
printf "Port:         %s\n" "$PORT"
printf "GPU layers:   %s\n" "$NGL_VAL"
printf "CPU MoE:      %s\n" "$N_CPU_MOE"
printf "Context:      %s\n" "$CTX_VAL"
printf "KV cache:     %s\n" "$CACHE_TYPE"
printf "Batch:        %s\n" "$BATCH_VAL"
printf "UBatch:       %s\n" "$UBATCH_VAL"
printf "Threads:      %s\n" "$THREADS"
printf "================================\n\n"

# Change to llama.cpp binary directory
cd ~/workspace/ai/llama/llama.cpp/build/bin || exit 1

# Build the command array
CMD=(
    ./llama-server
    -m "/home/brian/workspace/ai/models/$LLM"
    -c "$CTX_VAL"
    -np 1
    --host 0.0.0.0
    --port "$PORT"
    -ngl "$NGL_VAL"
    --load-mode none
    --flash-attn on
    --reasoning-budget 0
    --jinja
    -b "$BATCH_VAL"
    -ub "$UBATCH_VAL"
    -ctk "$CACHE_TYPE"
    -ctv "$CACHE_TYPE"
    -t "$THREADS"
)

# Add CPU MoE option if enabled
if [[ "$N_CPU_MOE" -gt 0 ]]; then
    CMD+=(--n-cpu-moe "$N_CPU_MOE")
fi

# Execute the command
exec "${CMD[@]}"

