#/bin/bash
set -x

./llama.cpp/build/bin/llama-server \
    -m /home/brian/workspace/ai/models/gpt-oss-20b-MXFP4.gguf \
    -c 8192 \
    -ngl 8 \
    -t 8 \
    --tools read_file \
    --mcp-servers-config /home/brian/workspace/ai/mcp/file-system/file-system.json \
    --port 8080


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

