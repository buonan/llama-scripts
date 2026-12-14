
#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# GPT-OSS 20B MXFP4 - RTX 4060 8GB optimized launcher
# Hardware: RTX 4060 8GB + 64GB system RAM
# ============================================================

MODEL="/home/brian/workspace/ai/models/gpt-oss-20b-MXFP4.gguf"
ALIAS="local-model"
LLAMA_SERVER="/home/brian/workspace/ai/llama/llama.cpp/build/bin/llama-server"
LLAMA_BIN_DIR="/home/brian/workspace/ai/llama/llama.cpp/build/bin"
export LD_LIBRARY_PATH="${LLAMA_BIN_DIR}:${LD_LIBRARY_PATH:-}"

PORT="${PORT:-8080}"
HOST="${HOST:-0.0.0.0}"

CTX="${CTX:-32768}"
THREADS="${THREADS:-8}"
BATCH="${BATCH:-512}"
UBATCH="${UBATCH:-256}"
KV_CACHE="${KV_CACHE:-q8_0}"

# Try more GPU layers first; fall back if CUDA allocation fails.
GPU_LAYER_TRIALS=(13 12 10 8 6)

LOG_DIR="${HOME}/llama-logs"
mkdir -p "$LOG_DIR"

TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

echo "============================================================"
echo " GPT-OSS 20B MXFP4 - Optimized Launcher"
echo "============================================================"
echo "Model:       $MODEL"
echo "Alias:       $ALIAS"
echo "Host:        $HOST"
echo "Port:        $PORT"
echo "Context:     $CTX"
echo "Threads:     $THREADS"
echo "Batch:       $BATCH"
echo "UBatch:      $UBATCH"
echo "KV cache:    $KV_CACHE"
echo "GPU trials:  ${GPU_LAYER_TRIALS[*]}"
echo "============================================================"

if [[ ! -f "$MODEL" ]]; then
    echo "ERROR: Model not found: $MODEL"
    exit 1
fi

if [[ ! -x "$LLAMA_SERVER" ]]; then
    echo "ERROR: llama-server not found: $LLAMA_SERVER"
    exit 1
fi

for NGL in "${GPU_LAYER_TRIALS[@]}"; do

    LOG="${LOG_DIR}/gpt-oss-20b-ngl${NGL}-${TIMESTAMP}.log"

    echo
    echo "============================================================"
    echo "Trying GPU layers: $NGL"
    echo "Log: $LOG"
    echo "============================================================"

    CMD=(
        "$LLAMA_SERVER"
        -m "$MODEL"
        --alias "$ALIAS" 
        -c "$CTX"
        -np 1
        --host "$HOST"
        --port "$PORT"
        -ngl "$NGL"
        --load-mode none
        --flash-attn on
        --jinja
        -b "$BATCH"
        -ub "$UBATCH"
        -ctk "$KV_CACHE"
        -ctv "$KV_CACHE"
        -t "$THREADS"
    )

    set +e
    "${CMD[@]}" 2>&1 | tee "$LOG"
    STATUS=${PIPESTATUS[0]}
    set -e

    if [[ "$STATUS" -eq 0 ]]; then
        echo "llama-server exited normally."
        exit 0
    fi

    # Only retry if the failure looks like GPU memory allocation.
    if grep -Eiq \
        "out of memory|cuda.*alloc|failed to allocate|allocation failed|insufficient.*memory" \
        "$LOG"; then

        echo "GPU memory allocation failure at NGL=$NGL"

        if [[ "$NGL" == "${GPU_LAYER_TRIALS[-1]}" ]]; then
            echo "All GPU layer trials exhausted."
            exit "$STATUS"
        fi

        echo "Retrying with fewer GPU layers..."
        sleep 2
    else
        echo "Server failed for a reason other than detected GPU OOM."
        echo "Not retrying automatically."
        exit "$STATUS"
    fi
done

echo "Unable to start GPT-OSS."
exit 1

