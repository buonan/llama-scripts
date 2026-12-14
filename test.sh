#!/bin/bash

for n in 36 37 38 39 40; do
    echo "===== TESTING NGL=$n ====="
    NGL_VAL=$n LLM=Qwen2.5-14B-Instruct-Q4_K_M.gguf ./launch-llama.sh
    # Ctrl-C after it finishes loading
    # Note: the script will run until you stop it.
done
