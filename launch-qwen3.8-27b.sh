
#!/usr/bin/env bash
set -Eeuo pipefail

# Qwen3.8-27B - RTX 4060 Laptop 8GB / 64GB RAM

MODEL="${MODEL:-qwen3.8-27b/Qwen3.8-27B-UD-Q4_K_M.gguf}"
MODEL_DIR="${MODEL_DIR:-./models}"
MODEL_PATH="${MODEL_DIR}/${MODEL}"

LLAMA_SERVER="${LLAMA_SERVER:-./llama.cpp/build/bin/llama-server}"

HOST="${HOST:-0.0.0.0}"
PORT="${PORT:-8080}"

# Conservative GPU offload
NGL="${NGL:-24}"
THREADS="${THREADS:-12}"

# Context and batching
CTX="${CTX:-32768}"
BATCH="${BATCH:-256}"
UBATCH="${UBATCH:-128}"

# Memory
CACHE_K="${CACHE_K:-q4_0}"
CACHE_V="${CACHE_V:-q4_0}"

if [[ ! -x "$LLAMA_SERVER" ]]; then
    echo "ERROR: llama-server not found: $LLAMA_SERVER"
    exit 1
fi

if [[ ! -f "$MODEL_PATH" ]]; then
    echo "ERROR: Model not found: $MODEL_PATH"
    exit 1
fi

echo "============================================================"
echo " Qwen3.8-27B"
echo "============================================================"
echo "Model:      $MODEL_PATH"
echo "GPU layers: $NGL"
echo "Context:    $CTX"
echo "Threads:    $THREADS"
echo "Batch:      $BATCH"
echo "Ubatch:     $UBATCH"
echo "KV cache:   $CACHE_K / $CACHE_V"
echo "Port:       $PORT"
echo "============================================================"

exec "$LLAMA_SERVER" \
    --model "$MODEL_PATH" \
    --alias "qwen3.8-27b" \
    --host "$HOST" \
    --port "$PORT" \
    --ctx-size "$CTX" \
    --parallel 1 \
    --n-gpu-layers "$NGL" \
    --threads "$THREADS" \
    --batch-size "$BATCH" \
    --ubatch-size "$UBATCH" \
    --flash-attn on \
    --cache-type-k "$CACHE_K" \
    --cache-type-v "$CACHE_V" \
    --jinja \
    --load-mode none \
    --n-predict 8192

