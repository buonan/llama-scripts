#!/bin/bash
set -x

./build/bin/llama-server   -hf $1   --host 127.0.0.1   --port 8081   -c 16384   -ngl 0   -np 1   -t 8   --no-kv-offload   --no-mmproj-offload   --jinja

