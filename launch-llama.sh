
#!/usr/bin/env bash
# launch-llama.sh – Unified launcher for llama.cpp
#
# Usage:
#   ./launch-llama.sh
#   ./launch-llama.sh qwen4-balanced
#   ./launch-llama.sh gpt-oss-120b-balanced
#   ./launch-llama.sh gpt-oss-120b-hybrid
#   ./launch-llama.sh ./custom.env
#   ./launch-llama.sh --model other.gguf
#   ./launch-llama.sh --model other.gguf custom
#   LLM=other.gguf ./launch-llama.sh
#   ./launch-llama.sh --help

set -euo pipefail

# ------------------------------------------------------------------
# Directories
# ------------------------------------------------------------------

AI_ROOT="${AI_ROOT:-$HOME/workspace/ai}"
LLAMA_ROOT="${LLAMA_ROOT:~$AI_ROOT/llama}"
MODELS_DIR="${MODELS_DIR:-$AI_ROOT/models}"
PROFILES_DIR="${PROFILES_DIR:-$LLAMA_ROOT/profiles}"
LLAMA_BIN_DIR="${LLAMA_BIN_DIR:-$LLAMA_ROOT/llama.cpp/build/bin}"

PROFILE_LOADED=false
PROFILE_PATH=""
PROFILE_NAME=""
MODEL_OVERRIDE=""

# ------------------------------------------------------------------
# Model descriptions
# ------------------------------------------------------------------

declare -A MODEL_DESCS=(
    ["gpt-oss-120b-balanced"]="GPT-OSS 120B MXFP4 - experimental CPU MoE, 64GB+ RAM."
    ["gpt-oss-120b-hybrid"]="GPT-OSS 120B MXFP4 - experimental CPU MoE, 64GB+ RAM."
    ["gpt-oss-20b"]="GPT-OSS 20B MXFP4 - reasoning and MCP orchestration."
    ["qwen4-35b-a3b"]="Qwen4-35B-A3B - MoE, coding and ComfyUI pipelines."
    ["qwen3-30b-a3b"]="Qwen3-30B-A3B - MCP inference and general use."
    ["qwen3.8-unsloth-27b"]="Qwen3.8-Unsloth-27B - large-scale generation."
    ["qwen3-30b-a3b-opt"]="Qwen3-30B-A3B-Opt - speed optimized."
    ["qwen3-30b-a3b-opt2"]="Qwen3-30B-A3B-Opt2 - low latency."
    ["qwen3.6-unslot-35b"]="Qwen3.6-Unsloth-35B - high-capacity MoE."
    ["qwen3.6-unslot-35b-opt"]="Qwen3.6-Unsloth-35B-Opt - optimized MCP."
    ["qwen3-8-unsloth-27b"]="Qwen3.8-Unsloth-27B - general purpose."
    ["qwen2.5-14b"]="Qwen2.5-14B - compact local inference."
    ["qwen2.5-7b"]="Qwen2.5-7B - lightweight inference."
    ["llama3.1-8b"]="Llama-3.1-8B - baseline model."
)

# ------------------------------------------------------------------
# Help
# ------------------------------------------------------------------

usage() {
    cat <<EOF
Usage: $(basename "$0") [options] [profile]

Options:
  --help           Show this help message
  --model NAME     Override the model

Arguments:
  profile          Optional .env profile name or path

Examples:
  $0
  $0 qwen4-balanced
  $0 gpt-oss-120b-balanced
  $0 ./custom.env
  $0 --model other.gguf
  LLM=other.gguf $0

Model descriptions:
EOF

    for key in "${!MODEL_DESCS[@]}"; do
        printf "  %-30s %s\n" "$key" "${MODEL_DESCS[$key]}"
    done | sort

    printf "\nAvailable profiles:\n"

    for file in "$PROFILES_DIR"/*.env; do
        [[ -f "$file" ]] || continue
        printf "  %s\n" "$(basename "$file" .env)"
    done

    printf "\n"
}

# ------------------------------------------------------------------
# Parse command-line arguments
# ------------------------------------------------------------------

mkdir -p /tmp/llama-slot-save

while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h)
            usage
            exit 0
            ;;
        --model)
            if [[ -z "${2:-}" ]]; then
                echo "Error: --model requires a model name." >&2
                exit 1
            fi
            MODEL_OVERRIDE="$2"
            shift 2
            ;;
        -*)
            echo "Error: Unknown option: $1" >&2
            exit 1
            ;;
        *)
            if [[ -n "$PROFILE_NAME" ]]; then
                echo "Error: Only one profile may be specified." >&2
                exit 1
            fi
            PROFILE_NAME="$1"
            shift
            ;;
    esac
done

# ------------------------------------------------------------------
# Preserve inline environment overrides
# ------------------------------------------------------------------

CONFIG_VARS=(
    LLM
    PORT
    HOST
    NGL_VAL
    NGL
    THREADS
    N_CPU_MOE
    CPU_MOE
    CTX_VAL
    FIT_VAL
    FIT_MODE
    CACHE_TYPE
    BATCH_VAL
    UBATCH_VAL
    LOAD_MODE
    REASONING_BUDGET
    PARALLEL
    EXTRA_ARGS
)

declare -A ENV_OVERRIDES=()

for var in "${CONFIG_VARS[@]}"; do
    if [[ -v "$var" ]]; then
        ENV_OVERRIDES["$var"]="${!var}"
    fi
done

# ------------------------------------------------------------------
# Load optional profile
# ------------------------------------------------------------------

if [[ -n "$PROFILE_NAME" ]]; then

    PROFILE_PATH="$PROFILE_NAME"

    if [[ ! -f "$PROFILE_PATH" ]]; then
        PROFILE_PATH="$PROFILES_DIR/${PROFILE_NAME%.env}.env"
    fi

    if [[ ! -f "$PROFILE_PATH" ]]; then
        echo "Error: Profile '$PROFILE_NAME' not found." >&2
        echo "Checked: $PROFILE_PATH" >&2
        exit 1
    fi

    echo "Loading profile: $PROFILE_PATH"

    set -a
    # shellcheck disable=SC1090
    source "$PROFILE_PATH"
    set +a

    PROFILE_LOADED=true
fi

# Restore inline environment overrides
for var in "${!ENV_OVERRIDES[@]}"; do
    printf -v "$var" '%s' "${ENV_OVERRIDES[$var]}"
done

# Explicit --model takes precedence
if [[ -n "$MODEL_OVERRIDE" ]]; then
    LLM="$MODEL_OVERRIDE"
fi

# ------------------------------------------------------------------
# Default values
# ------------------------------------------------------------------

LLM="${LLM:-Qwen3.6-35B-A3B-UD-Q4_K_M.gguf}"

PORT="${PORT:-8080}"
HOST="${HOST:-0.0.0.0}"

NGL_VAL="${NGL_VAL:-${NGL:-12}}"
THREADS="${THREADS:-12}"

CPU_MOE="${CPU_MOE:-false}"
N_CPU_MOE="${N_CPU_MOE:-0}"

CTX_VAL="${CTX_VAL:-32768}"

FIT_VAL="${FIT_VAL:-8192}"
FIT_MODE="${FIT_MODE:-default}"

CACHE_TYPE="${CACHE_TYPE:-q8_0}"

BATCH_VAL="${BATCH_VAL:-2048}"
UBATCH_VAL="${UBATCH_VAL:-1024}"

LOAD_MODE="${LOAD_MODE:-none}"

REASONING_BUDGET="${REASONING_BUDGET:-0}"
PARALLEL="${PARALLEL:-1}"

EXTRA_ARGS="${EXTRA_ARGS:-}"

# ------------------------------------------------------------------
# Auto-detect model type
# Only applied when no profile was loaded
# ------------------------------------------------------------------

if [[ "$PROFILE_LOADED" == false ]]; then

    LLM_LOWER="${LLM,,}"

    case "$LLM_LOWER" in

        *gpt-oss-120b*)
            echo "Detected GPT-OSS 120B (MXFP4 MoE)"

            NGL_VAL=99
            CPU_MOE=true
            N_CPU_MOE=0

            CTX_VAL=4096
            CACHE_TYPE="q8_0"

            BATCH_VAL=256
            UBATCH_VAL=128
            THREADS=8

            LOAD_MODE="mmap"
            FIT_MODE="on"
            REASONING_BUDGET=-1

            ;;

        *gpt-oss-20b*)
            echo "Detected GPT-OSS 20B (MXFP4 MoE)"

            NGL_VAL=99
            CPU_MOE=true
            N_CPU_MOE=0

            CTX_VAL=16384
            CACHE_TYPE="q8_0"

            BATCH_VAL=512
            UBATCH_VAL=128
            THREADS=8

            LOAD_MODE="mmap"
            FIT_MODE="on"
            REASONING_BUDGET=-1

            ;;

        *qwen4-35b-a3b*|*qwen3.6-35b-a3b*)
            echo "Detected Qwen4-35B-A3B|qwen3.6-35b-a3b (MoE + N-gram)"

            [[ "$NGL_VAL" == "12" ]] && NGL_VAL=99

            CTX_VAL=24576
            CACHE_TYPE="q8_0"

            BATCH_VAL=512
            UBATCH_VAL=256
            THREADS=12

            N_CPU_MOE=0
            LOAD_MODE="mmap"

            EXTRA_ARGS="--lazy-mode on -ot per_layer_token_embd=CPU -ot \\.ffn_.*_exps\\.=CPU --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0 $EXTRA_ARGS"

            # Vision projector
            if [[ "$LLM" = /* ]]; then
                MMPROJ_PATH="$(dirname "$LLM")/mmproj-BF16.gguf"
            else
                MMPROJ_PATH="$MODELS_DIR/$(dirname "$LLM")/mmproj-BF16.gguf"
            fi

            if [[ ! -f "$MMPROJ_PATH" ]]; then
                MMPROJ_PATH="$MODELS_DIR/mmproj-BF16.gguf"
            fi

            if [[ -f "$MMPROJ_PATH" ]]; then
                echo "Found vision projector: $MMPROJ_PATH"
                EXTRA_ARGS="--mmproj $MMPROJ_PATH --no-mmproj-offload $EXTRA_ARGS"
            fi

            ;;

        *qwen3-coder-30b-a3b*)
            echo "Detected Qwen3-Coder-30B-A3B (MoE)"

            CTX_VAL=16384
            CACHE_TYPE="q4_0"

            BATCH_VAL=512
            UBATCH_VAL=256
            THREADS=12

            N_CPU_MOE=0

            ;;

        *qwen2.5-coder-32b*)
            echo "Detected Qwen2.5-Coder-32B (Dense)"

            CTX_VAL=8192
            CACHE_TYPE="q4_0"

            BATCH_VAL=512
            UBATCH_VAL=256
            THREADS=12

            N_CPU_MOE=0

            ;;

        *30b*|*32b*|*35b*)
            echo "Detected generic 30B/32B/35B model"

            CTX_VAL=10000
            FIT_VAL=6144
            CACHE_TYPE="q4_0"

            BATCH_VAL=512
            UBATCH_VAL=256
            THREADS=12

            N_CPU_MOE=0

            ;;

        *12b*|*14b*)
            echo "Detected 12B/14B model"

            [[ "$NGL_VAL" == "12" ]] && NGL_VAL=41

            CTX_VAL=8192
            CACHE_TYPE="q4_0"

            BATCH_VAL=1024
            UBATCH_VAL=512
            THREADS=12

            N_CPU_MOE=0

            ;;

        *7b*|*8b*)
            echo "Detected 7B/8B model"

            [[ "$NGL_VAL" == "12" ]] && NGL_VAL=999

            CTX_VAL=8192
            CACHE_TYPE="q8_0"

            BATCH_VAL=1024
            UBATCH_VAL=512
            THREADS=12

            N_CPU_MOE=0

            ;;

        *)
            echo "Unknown model size. Using defaults."
            ;;

    esac
fi

# Preserve explicit environment overrides after auto-detection
for var in "${!ENV_OVERRIDES[@]}"; do
    printf -v "$var" '%s' "${ENV_OVERRIDES[$var]}"
done

if [[ -n "$MODEL_OVERRIDE" ]]; then
    LLM="$MODEL_OVERRIDE"
fi

# ------------------------------------------------------------------
# Resolve model path
# ------------------------------------------------------------------

if [[ "$LLM" = /* ]]; then
    MODEL_PATH="$LLM"
else
    MODEL_PATH="$MODELS_DIR/$LLM"
fi

LLAMA_SERVER="$LLAMA_BIN_DIR/llama-server"

# ------------------------------------------------------------------
# Validate files
# ------------------------------------------------------------------

if [[ ! -f "$MODEL_PATH" ]]; then
    echo "ERROR: Model file not found:" >&2
    echo "  $MODEL_PATH" >&2
    exit 1
fi

if [[ ! -x "$LLAMA_SERVER" ]]; then
    echo "ERROR: llama-server executable not found:" >&2
    echo "  $LLAMA_SERVER" >&2
    exit 1
fi

# ------------------------------------------------------------------
# Configuration banner
# ------------------------------------------------------------------

printf "\n===== Launch Configuration =====\n"

printf "Profile:       %s\n" "${PROFILE_NAME:-none (auto-detect)}"
printf "Model:         %s\n" "$MODEL_PATH"
printf "Model size:    %s\n" "$(du -h "$MODEL_PATH" | cut -f1)"

printf "Host:          %s\n" "$HOST"
printf "Port:          %s\n" "$PORT"

printf "GPU layers:    %s\n" "$NGL_VAL"
printf "Load mode:     %s\n" "$LOAD_MODE"

printf "CPU MoE:       %s\n" "$CPU_MOE"
printf "CPU MoE layers:%s\n" "$N_CPU_MOE"

printf "Context:       %s\n" "$CTX_VAL"
printf "KV cache:      %s\n" "$CACHE_TYPE"

printf "Batch:         %s\n" "$BATCH_VAL"
printf "UBatch:        %s\n" "$UBATCH_VAL"
printf "Threads:       %s\n" "$THREADS"

printf "Fit mode:      %s\n" "$FIT_MODE"
printf "Reason budget: %s\n" "$REASONING_BUDGET"
printf "Parallel:      %s\n" "$PARALLEL"

if [[ -n "$EXTRA_ARGS" ]]; then
    printf "Extra args:    %s\n" "$EXTRA_ARGS"
fi

printf "================================\n\n"

# ------------------------------------------------------------------
# System memory
# ------------------------------------------------------------------

free -h

printf "\n"

if command -v nvidia-smi >/dev/null 2>&1; then
    nvidia-smi || true
fi

# ------------------------------------------------------------------
# Change to binary directory
# ------------------------------------------------------------------

cd "$LLAMA_BIN_DIR"

# ------------------------------------------------------------------
# Build command array
# ------------------------------------------------------------------

CMD=(
    ./llama-server
    -m "$MODEL_PATH"
    -c "$CTX_VAL"
    -np "$PARALLEL"
    --host "$HOST"
    --port "$PORT"
    -ngl "$NGL_VAL"
    --load-mode "$LOAD_MODE"
    --flash-attn on
    --reasoning-budget "$REASONING_BUDGET"
    --jinja
    -b "$BATCH_VAL"
    -ub "$UBATCH_VAL"
    -ctk "$CACHE_TYPE"
    -ctv "$CACHE_TYPE"
    -t "$THREADS"
)

# ------------------------------------------------------------------
# CPU MoE offloading
# ------------------------------------------------------------------

if [[ "$CPU_MOE" == "true" || "$CPU_MOE" == "1" || "$CPU_MOE" == "on" ]]; then

    CMD+=(--cpu-moe)

elif [[ "$N_CPU_MOE" -gt 0 ]]; then

    CMD+=(--n-cpu-moe "$N_CPU_MOE")

fi

# ------------------------------------------------------------------
# Automatic GPU fitting
# ------------------------------------------------------------------

if [[ "$FIT_MODE" != "default" ]]; then
    CMD+=(--fit "$FIT_MODE")
fi

# ------------------------------------------------------------------
# Additional profile arguments
# ------------------------------------------------------------------

if [[ -n "$EXTRA_ARGS" ]]; then

    EXTRA_ARRAY=()

    read -r -a EXTRA_ARRAY <<< "${EXTRA_ARGS//$'\n'/ }"

    CMD+=("${EXTRA_ARRAY[@]}")

fi

# ------------------------------------------------------------------
# Print final command
# ------------------------------------------------------------------

printf "\n===== Executing Command =====\n"

printf '%q ' "${CMD[@]}"

printf "\n=============================\n\n"

# ------------------------------------------------------------------
# Execute
# ------------------------------------------------------------------

exec "${CMD[@]}"

