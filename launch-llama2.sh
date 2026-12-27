#!/bin/bash
# This script serves as the unified launcher for llama.cpp models.
# Usage:
#   ./launch-llama.sh                  # Uses default LLM + auto-detection
#   ./launch-llama.sh qwen4            # Loads ~/workspace/ai/profiles/qwen4.env
#   ./launch-llama.sh ./custom.env     # Loads a specific .env file path
#   LLM="other.gguf" ./launch-llama.sh # Inline env override + auto-detection
#   ./launch-llama.sh --help           # Show this help message

set -euo pipefail

# ------------------------------------------------------------------
#  Help / Usage
# ------------------------------------------------------------------
usage() {
cat <<'EOF'
Usage: $(basename "$0") [options] [profile]

Options:
  --help           Show this help message and exit

Arguments:
  profile          Optional .env profile name or path (default: auto-detect)

Examples:
  ./launch-llama.sh                # Auto-detect model and use default profile
  ./launch-llama.sh qwen4            # Load ~/workspace/ai/profiles/qwen4.env
  ./launch-llama.sh ./custom.env     # Load a custom .env file
EOF
}

# Handle --help before any other logic
if [[ "${1:-}" == "--help" ]]; then
    usage
    exit 0
fi

# ------------------------------------------------------------------
#  Variables and defaults
# ------------------------------------------------------------------

MODELS_DIR="/home/brian/workspace/ai/models"
PROFILES_DIR="/home/brian/workspace/ai/profiles"
PROFILE_LOADED=false

# 1. Load .env profile if passed as $1
if [[ -n "${1:-}" ]]; then
    PROFILE_PATH="$1"
    if [[ ! -f "$PROFILE_PATH" && -f "$PROFILES_DIR/${1%.env}.env" ]]; then
        PROFILE_PATH="$PROFILES_DIR/${1%.env}.env"
    fi

    if [[ -f "$PROFILE_PATH" ]]; then
        echo "Loading profile: $PROFILE_PATH"
        set -a
        # shellcheck disable=SC1090
        source "$PROFILE_PATH"
        set +a
        PROFILE_LOADED=true
    else
        echo "Error: Profile '$1' not found (checked '$1' and '$PROFILES_DIR/${1%.env}.env')."
        exit 1
    fi
fi

# 2. Default values (preserves values if already set by .env or inline env vars)
LLM="${LLM:-Qwen3.6-35B-A3B-UD-Q4_K_M.gguf}"
PORT="${PORT:-8080}"
NGL_VAL="${NGL_VAL:-${NGL:-12}}"
THREADS="${THREADS:-12}"
N_CPU_MOE="${N_CPU_MOE:-0}"
CTX_VAL="${CTX_VAL:-32768}"
FIT_VAL="${FIT_VAL:-8192}"
CACHE_TYPE="${CACHE_TYPE:-q8_0}"
BATCH_VAL="${BATCH_VAL:-2048}"
UBATCH_VAL="${UBATCH_VAL:-1024}"
LOAD_MODE="${LOAD_MODE:-none}"
EXTRA_ARGS="${EXTRA_ARGS:-}"

# 3. Auto-detect model type ONLY if no .env profile was loaded
if [[ "$PROFILE_LOADED" == false ]]; then
    LLM_LOWER=$(echo "$LLM" | tr '[:upper:]' '[:lower:]')

    if [[ "$LLM_LOWER" == *"qwen4-35b-a3b"* ]]; then
        echo "Detected Qwen4-35B-A3B (MoE + N-gram)"
        if [[ "$NGL_VAL" == "12" ]]; then NGL_VAL=99; fi
        CTX_VAL=24576
        CACHE_TYPE="q8_0"
        BATCH_VAL=512
        UBATCH_VAL=256
        THREADS=12
        N_CPU_MOE=0
        LOAD_MODE="mmap"
        EXTRA_ARGS="--lazy-mode on -ot per_layer_token_embd=CPU -ot \\.ffn_.*_exps\\.=CPU --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0 $EXTRA_ARGS"
        MMPROJ_PATH="$MODELS_DIR/$(dirname "$LLM")/mmproj-BF16.gguf"
        if [[ ! -f "$MMPROJ_PATH" ]]; then
            MMPROJ_PATH="$MODELS_DIR/mmproj-BF16.gguf"
        fi
        if [[ -f "$MMPROJ_PATH" ]]; then
            echo "Found vision projector: $MMPROJ_PATH"
            EXTRA_ARGS="--mmproj $MMPROJ_PATH --no-mmproj-offload $EXTRA_ARGS"
        fi
    elif [[ "$LLM_LOWER" == *"qwen3-coder-30b-a3b"* ]]; then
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
fi

# 4. Display final configuration
printf "\n===== Launch Configuration =====\n"
printf "Profile:      %s\n" "${1:-none (auto-detect)}"
printf "Model:        %s\n" "$LLM"
printf "Port:         %s\n" "$PORT"
printf "GPU layers:   %s\n" "$NGL_VAL"
printf "Load mode:    %s\n" "$LOAD_MODE"
printf "CPU MoE:      %s\n" "$N_CPU_MOE"
printf "Context:      %s\n" "$CTX_VAL"
printf "KV cache:     %s\n" "$CACHE_TYPE"
printf "Batch:        %s\n" "$BATCH_VAL"
printf "UBatch:       %s\n" "$UBATCH_VAL"
printf "Threads:      %s\n" "$THREADS"
if [[ -n "$EXTRA_ARGS" ]]; then
    printf "Extra args:   %s\n" "$EXTRA_ARGS"
fi
printf "================================\n\n"

# 5. Change to llama.cpp binary directory
cd ~/workspace/ai/llama/llama.cpp/build/bin || exit 1

# 6. Build the command array
CMD=(
    ./llama-server
    -m "$MODELS_DIR/$LLM"
    -c "$CTX_VAL"
    -np 1
    --host 0.0.0.0
    --port "$PORT"
    -ngl "$NGL_VAL"
    --load-mode "$LOAD_MODE"
    --flash-attn on
    --reasoning-budget 0
    --jinja
    -b "$BATCH_VAL"
    -ub "$UBATCH_VAL"
    -ctk "$CACHE_TYPE"
    -ctv "$CACHE_TYPE"
    -t "$THREADS"
)

if [[ "$N_CPU_MOE" -gt 0 ]]; then
    CMD+=(--n-cpu-moe "$N_CPU_MOE")
fi

if [[ -n "$EXTRA_ARGS" ]]; then
    # shellcheck disable=SC2206
    CMD+=( $EXTRA_ARGS )
fi

# 7. Execute the command
exec "${CMD[@]}"

