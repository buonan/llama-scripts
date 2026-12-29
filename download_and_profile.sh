
#!/usr/bin/env bash
#
# download_and_profile.sh v2.1
#
# Download GGUF models and generate launch-llama.sh profiles.
# Supports single-file and split GGUF models.
#
set -euo pipefail

# ============================================================
# Configuration
# ============================================================

AI_ROOT="${AI_ROOT:-$HOME/workspace/ai}"
MODELS_DIR="${MODELS_DIR:-$AI_ROOT/models}"
PROFILES_DIR="${PROFILES_DIR:-$AI_ROOT/profiles}"

# ============================================================
# Helpers
# ============================================================

fail() { echo "❌ $*" >&2; exit 1; }
info() { echo "ℹ️  $*"; }
ok()   { echo "✅ $*"; }

usage() {
    cat <<'EOF'
download_and_profile.sh v2.1

Usage:
  ./download_and_profile.sh <repo:quant> [profile]

Examples:

  ./download_and_profile.sh \
    bartowski/moonshotai_Kimi-Linear-48B-A3B-Instruct-GGUF:Q4_K_M \
    kimi-linear-48b

  ./download_and_profile.sh \
    unsloth/gpt-oss-20b-GGUF:MXFP4 \
    gpt-oss-20b

Options:
  -h, --help    Show this help

Features:
  - Downloads GGUF models using Hugging Face CLI
  - Reuses previously downloaded models
  - Supports split GGUF files
  - Generates model-specific profiles
  - Validates generated profile syntax
  - Protects existing profiles from overwrite

EOF
}

# ============================================================
# Argument parsing
# ============================================================

if [[ $# -eq 0 ]]; then
    usage
    exit 1
fi

case "$1" in
    -h|--help)
        usage
        exit 0
        ;;
esac

[[ $# -le 2 ]] || fail "Too many arguments."

SPEC="$1"

[[ "$SPEC" == *:* ]] || \
    fail "Specify repository and quantization: repo:Q4_K_M"

HF_REPO="${SPEC%:*}"
QUANT="${SPEC##*:}"

REPO_NAME="${HF_REPO##*/}"
PROFILE="${2:-$REPO_NAME}"

[[ "$HF_REPO" =~ ^[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]] || \
    fail "Invalid Hugging Face repository."

[[ "$QUANT" =~ ^[a-zA-Z0-9_-]+$ ]] || \
    fail "Invalid quantization."

[[ "$PROFILE" =~ ^[a-zA-Z0-9_.-]+$ ]] || \
    fail "Invalid profile name."

command -v hf >/dev/null 2>&1 || \
    fail "Hugging Face CLI (hf) is not installed."

# ============================================================
# Resolve directories
# ============================================================

MODEL_DIR="$MODELS_DIR/$HF_REPO/$QUANT"
PROFILE_PATH="$PROFILES_DIR/$PROFILE.env"

[[ ! -e "$PROFILE_PATH" && ! -L "$PROFILE_PATH" ]] || \
    fail "Profile already exists: $PROFILE_PATH"

mkdir -p "$MODEL_DIR" "$PROFILES_DIR"

# ============================================================
# Download model
# ============================================================

echo
echo "===== Model Download ====="
echo "Repository:   $HF_REPO"
echo "Quantization: $QUANT"
echo "Destination:  $MODEL_DIR"
echo "Profile:      $PROFILE"
echo "=========================="
echo

info "Downloading or verifying existing model..."

hf download "$HF_REPO" \
    --include "*${QUANT}.gguf" \
    --include "*${QUANT}-*.gguf" \
    --local-dir "$MODEL_DIR" \
    || fail "Download failed."

# ============================================================
# Resolve GGUF files
# ============================================================

mapfile -d '' -t GGUF_FILES < <(
    find "$MODEL_DIR" -type f \
        \( -iname "*${QUANT}.gguf" \
        -o -iname "*${QUANT}-*.gguf" \) \
        ! -iname '*mmproj*' \
        -print0 | sort -z
)

[[ ${#GGUF_FILES[@]} -gt 0 ]] || \
    fail "No matching GGUF files found."

MODEL_FILE=""

if [[ ${#GGUF_FILES[@]} -eq 1 ]]; then

    MODEL_FILE="${GGUF_FILES[0]}"

else

    for file in "${GGUF_FILES[@]}"; do

        if [[ "$file" =~ -00001-of-[0-9]+\.gguf$ ]]; then

            [[ -z "$MODEL_FILE" ]] || \
                fail "Multiple split models found."

            MODEL_FILE="$file"

        fi

    done

    [[ -n "$MODEL_FILE" ]] || \
        fail "Cannot identify first GGUF shard."

fi

# ============================================================
# Validate split GGUF files
# ============================================================

if [[ "$MODEL_FILE" =~ ^(.*)-([0-9]+)-of-([0-9]+)\.gguf$ ]]; then

    SHARD_PREFIX="${BASH_REMATCH[1]}"
    SHARD_NUMBER="${BASH_REMATCH[2]}"
    SHARD_TOTAL="${BASH_REMATCH[3]}"
    SHARD_WIDTH="${#SHARD_NUMBER}"

    TOTAL=$((10#$SHARD_TOTAL))

    info "Validating $TOTAL GGUF shards..."

    for ((i=1; i<=TOTAL; i++)); do

        printf -v SHARD_ID "%0${SHARD_WIDTH}d" "$i"

        SHARD_FILE="${SHARD_PREFIX}-${SHARD_ID}-of-${SHARD_TOTAL}.gguf"

        [[ -s "$SHARD_FILE" ]] || \
            fail "Missing or empty shard: $SHARD_FILE"

    done

    ok "All $TOTAL GGUF shards are present."

fi

[[ -s "$MODEL_FILE" ]] || \
    fail "Model file is empty or missing."

MODEL_SIZE=$(du -sh "$MODEL_DIR" | cut -f1)

ok "Model downloaded or verified."
info "Model file: $MODEL_FILE"
info "Disk usage: $MODEL_SIZE"

# ============================================================
# Default configuration
# ============================================================

HOST="127.0.0.1"
PORT=8080

CTX=8192
CACHE="q8_0"

GPU=99
TH=8

CPU_MOE=false
N_CPU_MOE=0

BATCH=512
UBATCH=128

LOAD_MODE="mmap"
FIT="on"
PARALLEL=1
REASONING_BUDGET=-1

EXTRA="--fit-target 1024"

MODEL_NAME="${HF_REPO,,}"

# ============================================================
# Model-specific configuration
# ============================================================

case "$MODEL_NAME" in

    # --------------------------------------------------------
    # Kimi Linear 48B-A3B
    # --------------------------------------------------------

    *kimi-linear-48b*)

        CTX=16384
        CACHE="f16"

        GPU=99
        TH=8

        CPU_MOE=true
        N_CPU_MOE=0

        BATCH=512
        UBATCH=128

        EXTRA="--fit-target 1024"

        ;;

    # --------------------------------------------------------
    # Kimi Vision Language
    # CPU-only to preserve GPU for ComfyUI
    # --------------------------------------------------------

    *kimi-vl*)

        PORT=8083

        CTX=16384
        CACHE="f16"

        GPU=0
        TH=8

        CPU_MOE=false

        BATCH=512
        UBATCH=128

        EXTRA="--no-kv-offload --no-mmproj-offload"

        ;;

    # --------------------------------------------------------
    # GPT-OSS 120B
    # --------------------------------------------------------

    *gpt-oss-120b*)

        CTX=16384
        CACHE="q8_0"

        GPU=99
        TH=8

        CPU_MOE=true

        BATCH=256
        UBATCH=128

        EXTRA="--fit-target 1024"

        ;;

    # --------------------------------------------------------
    # GPT-OSS 20B
    # --------------------------------------------------------

    *gpt-oss-20b*)

        CTX=16384
        CACHE="q8_0"

        GPU=99
        TH=8

        CPU_MOE=true

        BATCH=512
        UBATCH=128

        ;;

    # --------------------------------------------------------
    # Qwen 35B / 30B MoE
    # --------------------------------------------------------

    *35b*a3b*|*30b*a3b*)

        CTX=24576
        CACHE="q8_0"

        GPU=99
        TH=12

        CPU_MOE=true

        BATCH=512
        UBATCH=128

        ;;

    # --------------------------------------------------------
    # Large dense models
    # --------------------------------------------------------

    *72b*|*70b*)

        CTX=8192
        CACHE="q8_0"

        GPU=99
        TH=8

        CPU_MOE=false

        BATCH=256
        UBATCH=128

        ;;

    # --------------------------------------------------------
    # Medium dense models
    # --------------------------------------------------------

    *27b*|*32b*)

        CTX=16384
        CACHE="q8_0"

        GPU=99
        TH=8

        CPU_MOE=false

        BATCH=512
        UBATCH=128

        ;;

    # --------------------------------------------------------
    # Small models
    # --------------------------------------------------------

    *9b*|*8b*|*7b*)

        CTX=16384
        CACHE="q8_0"

        GPU=99
        TH=8

        CPU_MOE=false

        BATCH=512
        UBATCH=128

        ;;

    # --------------------------------------------------------
    # Very small models
    # --------------------------------------------------------

    *4b*|*3b*|*2b*|*1b*)

        CTX=8192
        CACHE="q8_0"

        GPU=99
        TH=8

        CPU_MOE=false

        BATCH=512
        UBATCH=128

        ;;

esac

# ============================================================
# Generate clean profile
# No GPT-OSS template inheritance
# ============================================================

TMP_PROFILE=$(mktemp "$PROFILES_DIR/.profile.XXXXXX")

trap 'rm -f "$TMP_PROFILE"' EXIT

cat > "$TMP_PROFILE" <<EOF
# ============================================================
# Auto-generated llama.cpp profile
# ============================================================
# Profile:      $PROFILE
# Repository:   $HF_REPO
# Quantization: $QUANT
# Disk usage:   $MODEL_SIZE
# Created:      $(date -Iseconds)
# Generator:    download_and_profile.sh v2.1
# ============================================================

EOF

set_var() {

    local key="$1"
    local value="$2"

    printf '%s=%q\n' "$key" "$value" >> "$TMP_PROFILE"

}

# Model

echo "# Model configuration" >> "$TMP_PROFILE"

set_var LLM "$MODEL_FILE"
set_var LOAD_MODE "$LOAD_MODE"

echo >> "$TMP_PROFILE"

# Server

echo "# Server configuration" >> "$TMP_PROFILE"

set_var HOST "$HOST"
set_var PORT "$PORT"
set_var PARALLEL "$PARALLEL"

echo >> "$TMP_PROFILE"

# GPU / CPU

echo "# GPU and CPU offloading" >> "$TMP_PROFILE"

set_var NGL_VAL "$GPU"
set_var CPU_MOE "$CPU_MOE"
set_var N_CPU_MOE "$N_CPU_MOE"
set_var FIT_MODE "$FIT"

echo >> "$TMP_PROFILE"

# Context

echo "# Context and KV cache" >> "$TMP_PROFILE"

set_var CTX_VAL "$CTX"
set_var CACHE_TYPE "$CACHE"

echo >> "$TMP_PROFILE"

# Performance

echo "# Performance configuration" >> "$TMP_PROFILE"

set_var THREADS "$TH"
set_var BATCH_VAL "$BATCH"
set_var UBATCH_VAL "$UBATCH"

echo >> "$TMP_PROFILE"

# Reasoning

echo "# Reasoning configuration" >> "$TMP_PROFILE"

set_var REASONING_BUDGET "$REASONING_BUDGET"

echo >> "$TMP_PROFILE"

# Additional arguments

echo "# Additional llama.cpp arguments" >> "$TMP_PROFILE"

set_var EXTRA_ARGS "$EXTRA"

# ============================================================
# Validate generated profile
# ============================================================

info "Validating generated profile..."

if ! bash -n "$TMP_PROFILE"; then

    echo
    echo "Generated profile:"
    echo "------------------------------------------------"
    cat -n "$TMP_PROFILE"
    echo "------------------------------------------------"

    fail "Generated profile contains invalid syntax."

fi

ok "Profile syntax is valid."

# ============================================================
# Save profile without overwriting
# ============================================================

ln "$TMP_PROFILE" "$PROFILE_PATH" || \
    fail "Cannot create profile; it may already exist."

rm -f "$TMP_PROFILE"

ok "Profile saved: $PROFILE_PATH"

# ============================================================
# Summary
# ============================================================

echo
echo "===== Generated Profile ====="
echo "Profile:        $PROFILE"
echo "Repository:     $HF_REPO"
echo "Quantization:   $QUANT"
echo "Model:          $MODEL_FILE"
echo "Disk usage:     $MODEL_SIZE"
echo "Host:           $HOST"
echo "Port:           $PORT"
echo "GPU layers:     $GPU"
echo "CPU MoE:        $CPU_MOE"
echo "CPU MoE layers: $N_CPU_MOE"
echo "Context:        $CTX"
echo "KV cache:       $CACHE"
echo "Threads:        $TH"
echo "Batch:          $BATCH"
echo "UBatch:         $UBATCH"
echo "Load mode:      $LOAD_MODE"
echo "Fit mode:       $FIT"
echo "Parallel:       $PARALLEL"
echo "Reason budget:  $REASONING_BUDGET"
echo "Extra args:     $EXTRA"
echo "Profile path:   $PROFILE_PATH"
echo "============================="
echo

# ============================================================
# Vision model reminder
# ============================================================

if [[ "$MODEL_NAME" == *kimi-vl* ]]; then

    info "Vision models require a compatible mmproj file."
    info "Configure the projector before launching."

fi

# ============================================================
# Completion
# ============================================================

ok "Model and profile are ready."

echo
echo "Review profile:"
echo "  cat \"$PROFILE_PATH\""
echo
echo "Start model:"
echo "  ./launch-llama.sh $PROFILE"
echo

exit 0


