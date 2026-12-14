# Set up
cd ~/workspace/llama/llama.cpp/build/bin
./llama-server \
  -m ../../../models/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf \
  -ngl 10 \
  -c 16384 \
  --reasoning on \
  --reasoning-effort high \
  --host 127.0.0.1 \
  --port 8080

-or-

./llama-server   -m ../../../models/Qwen2.5-32B-Instruct-Q4_K_M.gguf  --host 127.0.0.1   --port 8080   --ctx-size 32768   --n-gpu-layers 999   --jinja

cd ~/workspace/llama/agents/local-coding-agent-fixed
source .venv/bin/activate
python3 main.py