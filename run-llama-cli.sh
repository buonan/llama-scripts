
#!/bin/bash
set -euo pipefail
set -x

MODEL="${1:-gpt-oss-20b-MXFP4.gguf}"
MODEL_PATH="$HOME/workspace/ai/models/$MODEL"

if [[ ! -f "$MODEL_PATH" ]]; then
    echo "ERROR: Model not found: $MODEL_PATH"
    exit 1
fi

./llama.cpp/build/bin/llama-cli \
  -m "$MODEL_PATH" \
  -c 8192 \
  -ngl 8 \
  -t 8 \
  -n 2048 \
  -ctk q8_0 \
  -ctv q8_0

