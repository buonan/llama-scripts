#!/bin/bash
set -x

# ============================================================================

# Smart llama.cpp launcher

#

# Hardware target:

# RTX 4060 Laptop 8GB

# 64GB system RAM

#

# Supported environment variables:

#

# LLM       Model filename

# PORT      llama-server port

# NGL_VAL   Number of GPU layers

# NGL       Alias for NGL_VAL

#

# Examples:

#

# ./smart_start_local_llm.sh

#

# LLM=Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf \

# ./smart_start_local_llm.sh

#

# NGL_VAL=16 \

# LLM=Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf \

# ./smart_start_local_llm.sh

#

# NGL=24 \

# LLM=Qwen2.5-Coder-32B-Instruct-Q4_K_M.gguf \

# ./smart_start_local_llm.sh

#

# ============================================================================

# ============================================================================

# Environment variables

# ============================================================================

LLM="${LLM:-Qwen3.6-35B-A3B-UD-Q4_K_M.gguf}"
PORT="${PORT:-8080}"

# Support both NGL_VAL and the older NGL variable.

#

# Priority:

# 1. NGL_VAL

# 2. NGL

# 3. 12

#

NGL_VAL="${NGL_VAL:-${NGL:-12}}"

echo "=============================================================="
echo "Smart llama.cpp launcher"
echo "=============================================================="
echo "Loading model: $LLM"
echo "Port:          $PORT"
echo "Initial GPU layers: $NGL_VAL"
echo "=============================================================="

# ============================================================================

# Convert filename to lowercase for robust model detection

# ============================================================================

LLM_LOWER=$(echo "$LLM" | tr '[:upper:]' '[:lower:]')

# ============================================================================

# Default settings

# ============================================================================

CTX_VAL=10000
FIT_VAL=8192
CACHE_TYPE="q8_0"
BATCH_VAL=2048
UBATCH_VAL=1024
THREADS=8

# MoE CPU experts.

#

# 0 means use the normal llama.cpp GPU-layer behavior.

#

# This is exposed separately because Qwen3-Coder is an MoE model and

# may benefit from moving some expert computation to CPU.

#

N_CPU_MOE=0

# ============================================================================

# Qwen3-Coder-30B-A3B

# ============================================================================

#

# MoE model.

#

# Important:

# Qwen3-Coder-30B-A3B is NOT the same architecture as

# Qwen2.5-Coder-32B.

#

# The Q4_K_M model is ~18.6GB, so it cannot fit completely into

# the RTX 4060's 8GB VRAM.

#

# Start conservatively with 12 GPU layers.

#

# ============================================================================

if [[ "$LLM_LOWER" == *"qwen3-coder-30b-a3b"* ]]; then

```
echo "=============================================================="
echo "Detected Qwen3-Coder-30B-A3B"
echo "MoE configuration for RTX 4060 8GB"
echo "=============================================================="

# Keep user supplied NGL_VAL.
#
# Default:
#   12 GPU layers
#
# Override with:
#
#   NGL_VAL=16 ...
#   NGL_VAL=20 ...
#
CTX_VAL=16384

# Q4 KV cache significantly reduces memory compared with Q8.
CACHE_TYPE="q4_0"

# Moderate values for an 8GB GPU.
BATCH_VAL=512
UBATCH_VAL=256

# More CPU threads for model data remaining in system RAM.
THREADS=12

# Start with normal MoE handling.
#
# We can benchmark --n-cpu-moe separately after the model loads.
N_CPU_MOE=0

echo "Model:       Qwen3-Coder-30B-A3B"
echo "Architecture: MoE"
echo "GPU layers:  $NGL_VAL"
echo "CPU MoE:     $N_CPU_MOE"
echo "Context:     $CTX_VAL"
echo "KV cache:    $CACHE_TYPE"
echo "Batch:       $BATCH_VAL"
echo "UBatch:      $UBATCH_VAL"
echo "Threads:     $THREADS"
```

# ============================================================================

# Qwen2.5-Coder-32B-Instruct

# ============================================================================

#

# Dense model.

#

# Do NOT use --n-cpu-moe.

#

# ============================================================================

elif [[ "$LLM_LOWER" == *"qwen2.5-coder-32b"* ]]; then

```
echo "=============================================================="
echo "Detected Qwen2.5-Coder-32B-Instruct"
echo "Dense configuration for RTX 4060 8GB"
echo "=============================================================="

CTX_VAL=8192
CACHE_TYPE="q4_0"

BATCH_VAL=512
UBATCH_VAL=256

THREADS=12

N_CPU_MOE=0

echo "Model:       Qwen2.5-Coder-32B"
echo "Architecture: Dense"
echo "GPU layers:  $NGL_VAL"
echo "Context:     $CTX_VAL"
echo "KV cache:    $CACHE_TYPE"
echo "Batch:       $BATCH_VAL"
echo "UBatch:      $UBATCH_VAL"
echo "Threads:     $THREADS"
```

# ============================================================================

# Generic 30B / 35B models

# ============================================================================

elif [[ "$LLM_LOWER" == *"30b"* || "$LLM_LOWER" == *"32b"* || "$LLM_LOWER" == *"35b"* ]]; then

```
echo "=============================================================="
echo "Detected generic 30B/32B/35B model"
echo "=============================================================="

CTX_VAL=10000
FIT_VAL=6144

CACHE_TYPE="q4_0"

BATCH_VAL=512
UBATCH_VAL=256

THREADS=12

N_CPU_MOE=0

echo "GPU layers: $NGL_VAL"
echo "Context:    $CTX_VAL"
echo "Cache:      $CACHE_TYPE"
echo "Batch:      $BATCH_VAL"
echo "UBatch:     $UBATCH_VAL"
echo "Threads:    $THREADS"
```

# ============================================================================

# 12B / 14B models

# ============================================================================

elif [[ "$LLM_LOWER" == *"12b"* || "$LLM_LOWER" == *"14b"* ]]; then

```
echo "=============================================================="
echo "Detected 12B/14B model"
echo "=============================================================="

# If the user did not explicitly override the default,
# use a more aggressive GPU-layer count.
if [[ "$NGL_VAL" == "12" ]]; then
    NGL_VAL=41
fi

CTX_VAL=8192
CACHE_TYPE="q4_0"

BATCH_VAL=1024
UBATCH_VAL=512

THREADS=12

N_CPU_MOE=0

echo "GPU layers: $NGL_VAL"
echo "Context:    $CTX_VAL"
echo "Cache:      $CACHE_TYPE"
echo "Batch:      $BATCH_VAL"
echo "UBatch:     $UBATCH_VAL"
echo "Threads:    $THREADS"
```

# ============================================================================

# 7B / 8B models

# ============================================================================

elif [[ "$LLM_LOWER" == *"7b"* || "$LLM_LOWER" == *"8b"* ]]; then

```
echo "=============================================================="
echo "Detected 7B/8B model"
echo "=============================================================="

# 999 tells llama.cpp to offload as many layers as possible.
#
# For these smaller models this is generally reasonable.
if [[ "$NGL_VAL" == "12" ]]; then
    NGL_VAL=999
fi

CTX_VAL=8192
CACHE_TYPE="q8_0"

BATCH_VAL=1024
UBATCH_VAL=512

THREADS=12

N_CPU_MOE=0

echo "GPU layers: $NGL_VAL"
echo "Context:    $CTX_VAL"
echo "Cache:      $CACHE_TYPE"
echo "Batch:      $BATCH_VAL"
echo "UBatch:     $UBATCH_VAL"
echo "Threads:    $THREADS"
```

# ============================================================================

# Unknown model

# ============================================================================

#

# IMPORTANT:

# Never automatically use -ngl 999 for an unknown model.

#

# That previously caused Qwen3-Coder-30B-A3B Q4_K_M to attempt to allocate

# the entire ~18.6GB model on the 8GB GPU.

#

# ============================================================================

else

```
echo "=============================================================="
echo "Unknown model size"
echo "Keeping user/default GPU layer setting."
echo "=============================================================="

echo "GPU layers: $NGL_VAL"
```

fi

# ============================================================================

# Change to llama.cpp binary directory

# ============================================================================

cd ~/workspace/ai/llama/llama.cpp/build/bin || exit 1

# ============================================================================

# Display final configuration

# ============================================================================

echo
echo "=============================================================="
echo "Starting llama-server"
echo "=============================================================="
echo "Model:        $LLM"
echo "Port:         $PORT"
echo "GPU layers:   $NGL_VAL"
echo "CPU MoE:      $N_CPU_MOE"
echo "Context:      $CTX_VAL"
echo "KV cache:     $CACHE_TYPE"
echo "Batch:        $BATCH_VAL"
echo "UBatch:       $UBATCH_VAL"
echo "Threads:      $THREADS"
echo "=============================================================="
echo

# ============================================================================

# Build llama-server command

# ============================================================================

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

# ============================================================================

# Add CPU MoE option only when explicitly enabled

# ============================================================================

if [[ "$N_CPU_MOE" -gt 0 ]]; then
CMD+=(--n-cpu-moe "$N_CPU_MOE")
fi

# ============================================================================

# Start server

# ============================================================================

"${CMD[@]}"

EXIT_CODE=$?

echo
echo "=============================================================="
echo "llama-server exited"
echo "Exit code: $EXIT_CODE"
echo "=============================================================="

exit "$EXIT_CODE"

