#!/usr/bin/env bash
# download_and_profile.sh
#
# Usage:
#   ./download_and_profile.sh <hf_repo_id> [<profile_name>]
#
# Example:
#   ./download_and_profile.sh ggml-org/Qwen2.5-VL-3B-Instruct-GGUF:Q4_K_M
#   ./download_and_profile.sh ggml-org/Qwen2.5-VL-3B-Instruct-GGUF:Q4_K_M my-profile
#
set -euo pipefail

# --------------------------------------------------------------------
# Configuration
# --------------------------------------------------------------------
AI_ROOT="${AI_ROOT:-$HOME/workspace/ai}"
MODELS_DIR="${MODELS_DIR:-$AI_ROOT/models}"
PROFILES_DIR="${PROFILES_DIR:-$AI_ROOT/profiles}"
LLAMA_BIN="${LLAMA_BIN_DIR:-$AI_ROOT/llama/llama.cpp/build/bin/llama-server}"

# --------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------
fail()   { echo "❌ $*" >&2; exit 1; }
info()   { echo "ℹ️  $*"; }

# --------------------------------------------------------------------
# Argument parsing
# --------------------------------------------------------------------
if [[ $# -lt 1 ]]; then
    fail "Missing required <hf_repo_id> argument."
fi

HF_REPO="$1"
PROFILE="${2:-${HF_REPO##*/}}"   # default profile name = repo basename

# --------------------------------------------------------------------
# Resolve the output path
# --------------------------------------------------------------------
OUTFILE="${MODELS_DIR}/${HF_REPO}.gguf"          # keeps repo structure
OUTDIR=$(dirname "$OUTFILE")

# Create the target directory if needed
mkdir -p "$OUTDIR"

# --------------------------------------------------------------------
# Download!
# --------------------------------------------------------------------
# Note the short flag `-hf` (not `--hf`)
if [[ -f "$OUTFILE" ]]; then
    info "Model file already exists: $OUTFILE"
else
    info "Downloading $HF_REPO → $OUTFILE"
    "$LLAMA_BIN" -hf "$HF_REPO" --output "$OUTFILE" \
        || fail "Failed to download $HF_REPO"
    info "✔️  Download completed."
fi

# --------------------------------------------------------------------
# Inspect the model size & decide defaults
# --------------------------------------------------------------------
MODEL_SIZE_GB=$(du -h "$OUTFILE" | cut -f1)
info "Model size: $MODEL_SIZE_GB"

# Very small lookup table – add more entries if you need finer control.
case "${HF_REPO,,}" in
    *120b*) CTX=32768; CACHE="q8_0"; GPU=99; TH=8;   ;;
    *30b*|*35b*) CTX=24576; CACHE="q8_0"; GPU=99; TH=12;  ;;
    *8b*|*12b*) CTX=8192;  CACHE="q8_0"; GPU=12; TH=12;  ;;
    *7b*) CTX=8192;  CACHE="q8_0"; GPU=12; TH=12;  ;;
    *)      CTX=8192;  CACHE="q8_0"; GPU=12; TH=12;  ;;   # default
esac

# --------------------------------------------------------------------
# Create the .env profile
# --------------------------------------------------------------------
PROFILE_PATH="${PROFILES_DIR}/${PROFILE}.env"
TEMPLATE="${PROFILES_DIR}/gpt-oss-120b-balanced.env"

if [[ ! -f "$TEMPLATE" ]]; then
    fail "Template not found: $TEMPLATE"
fi

info "Creating profile: $PROFILE_PATH"
cp "$TEMPLATE" "$PROFILE_PATH"

# Patch the few key variables
sed -i \
    -e "s|^LLM=.*|LLM=${OUTFILE}|" \
    -e "s|^CTX_VAL=.*|CTX_VAL=${CTX}|" \
    -e "s|^CACHE_TYPE=.*|CACHE_TYPE=${CACHE}|" \
    -e "s|^NGL_VAL=.*|NGL_VAL=${GPU}|" \
    -e "s|^THREADS=.*|THREADS=${TH}|" \
    "$PROFILE_PATH"

info "✔️  Profile written: $PROFILE_PATH"

# --------------------------------------------------------------------
# Optional: launch immediately
# --------------------------------------------------------------------
# Uncomment the following line if you want the script to start the server
#   automatically after the download/profile step.
# ./launch-llama.sh "$PROFILE"

exit 0

