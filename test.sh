#!/bin/bash

for n in 36 37 38 39 40; do
    echo "===== TESTING NGL=$n ====="
    NGL=$n ./start_local_llm.sh Qwen2.5-14B-Instruct-Q4_K_M.gguf
    # Ctrl-C after it finishes loading
done
