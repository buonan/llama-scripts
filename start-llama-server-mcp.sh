#/bin/bash
set -x

mkdir -p /tmp/llama-slot-save 

MODEL="${1:-gpt-oss-20b-MXFP4.gguf}"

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
  --port 8080

#./llama.cpp/build/bin/llama-server \
#  -m ~/workspace/ai/models/gpt-oss-20b-MXFP4.gguf \
#  -c 32768 \
#  -np 1 \
#  -ngl 16 \
#  -t 8 \
#  -ctk q8_0 \
#  -ctv q8_0 \
#  --jinja \
#  --slot-save-path /tmp/llama-slot-save \
#  --tools read_file \
#  --mcp-servers-config ~/workspace/ai/mcp/file-system/file-system.json \
#  --host 127.0.0.1 \
#  --port 8080

#./llama.cpp/build/bin/llama-server \
#    -m /home/brian/workspace/ai/models/gpt-oss-20b-MXFP4.gguf \
#    -c 8192 \
#    -ngl 8 \
#    -t 8 \
#    --tools read_file \
#    --mcp-servers-config /home/brian/workspace/ai/mcp/file-system/file-system.json \
#    --port 8080

#./llama.cpp/build/bin/llama-server \
#  -m ~/workspace/ai/models/gpt-oss-20b-MXFP4.gguf \
#  -c 8192 \
#  -ngl 8 \
#  -t 8 \
#  -ctk q8_0 \
#  -ctv q8_0 \
#  --tools read_file \
#  --mcp-servers-config ~/workspace/ai/mcp/file-system/file-system.json \
#  --host 0.0.0.0 \
#  --port 8080

