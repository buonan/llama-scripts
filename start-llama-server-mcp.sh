#/bin/bash
set -x

mkdir -p /tmp/llama-slot-save 

# Faster less smart
#MODEL="${1:-gpt-oss-20b-MXFP4.gguf}"

# Slower more smart
MODEL="${1:-Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf}"

# 
# Best Performance
#
./llama.cpp/build/bin/llama-server \
  -m ~/workspace/ai/models/$MODEL \
  -c 64385 \
  -np 1 \
  --fit on \
  -fa on \
  -b 2048 \
  -ub 512 \
  -t 8 \
  -ctk q8_0 \
  -ctv q8_0 \
  --jinja \
  --slot-save-path /tmp/llama-slot-save \
  --tools read_file \
  --mcp-servers-config /home/brian/workspace/ai/mcp/mcp-servers.json \
  --host 127.0.0.1 \
  --port 8082

