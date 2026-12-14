# llama.cpp with CUDA Support

This guide explains how to build and run `llama.cpp` with CUDA acceleration on Ubuntu.

## System

This setup was tested with:

```text
OS:        Ubuntu 24.04.4 LTS
CPU:       Intel Core i7-13650HX
RAM:       64 GB
GPU:       NVIDIA GeForce RTX 4060 Laptop GPU
VRAM:      8 GB
CUDA:      13.0
Driver:    NVIDIA 580.65.06
```

---

# 1. Verify NVIDIA and CUDA

Verify that the NVIDIA GPU is detected:

```bash
nvidia-smi
```

Verify the CUDA compiler:

```bash
nvcc --version
```

Example:

```text
Cuda compilation tools, release 13.0
```

---

# 2. Install Build Dependencies

Update Ubuntu:

```bash
sudo apt update
sudo apt upgrade -y
```

Install the required build tools:

```bash
sudo apt install -y \
    git \
    cmake \
    build-essential
```

Verify CMake:

```bash
cmake --version
```

Verify the C++ compiler:

```bash
g++ --version
```

---

# 3. Clone llama.cpp

Clone the official repository:

```bash
git clone https://github.com/ggml-org/llama.cpp.git
```

Enter the project directory:

```bash
cd llama.cpp
```

---

# 4. Build llama.cpp with CUDA Support

Configure the project with CUDA enabled:

```bash
cmake -B build -DGGML_CUDA=ON -DCMAKE_BUILD_TYPE=Release
```

Build the project:

```bash
cmake --build build --config Release -j$(nproc)
```

The `-j$(nproc)` option uses all available CPU cores to speed up compilation.

After a successful build, the binaries should be located in:

```text
build/bin/
```

Important binaries include:

```text
llama-cli
llama-server
llama-quantize
```

---

# 5. Verify the Build

Run:

```bash
./build/bin/llama-cli --help
```

You should see the `llama-cli` command options.

To verify CUDA support during execution, load a model and look for CUDA/GPU-related messages in the startup output.

---

# 6. Create a Models Directory

Create a directory for GGUF models:

```bash
mkdir -p ~/models
```

Your directory structure might look like:

```text
~/llama.cpp/
~/models/
```

---

# 7. Download a GGUF Model

`llama.cpp` runs models in the GGUF format.

For a first test, start with a small model in the 3B-8B range.

Place the model in:

```text
~/models/
```

For example:

```text
~/models/model.gguf
```

---

# 8. Run a Model

Run a model using `llama-cli`:

```bash
./build/bin/llama-cli \
    -m ~/models/model.gguf \
    -p "Explain what llama.cpp is in simple terms."
```

---

# 9. Run an Interactive Chat

Start an interactive session:

```bash
./build/bin/llama-cli \
    -m ~/models/model.gguf \
    -cnv \
    -ngl 999
```

The `-ngl 999` option tells `llama.cpp` to attempt to offload as many model layers as possible to the GPU.

With an RTX 4060 Laptop GPU with 8 GB VRAM, the model size and quantization determine how many layers can actually fit.

If the model is too large, reduce GPU layers:

```bash
./build/bin/llama-cli \
    -m ~/models/model.gguf \
    -cnv \
    -ngl 20
```

---

# 10. Monitor GPU Usage

While the model is running, open another terminal:

```bash
watch -n 1 nvidia-smi
```

You should see GPU memory usage increase.

---

# 11. Run llama.cpp as a Local API Server

Start the server:

```bash
./build/bin/llama-server \
    -m ~/models/model.gguf \
    -ngl 999 \
    --host 127.0.0.1 \
    --port 8080
```

The server will be available locally at:

```text
http://localhost:8080
```

---

# 12. Test the Local API

Test the server:

```bash
curl http://localhost:8080/v1/models
```

Send a chat completion request:

```bash
curl http://localhost:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "messages": [
      {
        "role": "user",
        "content": "Explain Docker in one paragraph."
      }
    ]
  }'
```

---

# 13. Recommended Model Sizes for This Hardware

For:

```text
RTX 4060 Laptop GPU
8 GB VRAM
64 GB RAM
Intel i7-13650HX
```

Recommended ranges:

| Model Size | Recommendation | Notes |
|---|---|---|
| 1B-4B | Excellent | Very fast |
| 7B-8B | Excellent | Best interactive performance |
| 12B-14B | Very Good | Good intelligence/performance balance |
| 20B-32B | Good | Hybrid CPU/GPU inference |
| 70B | Experimental | Requires heavy RAM usage and is slower |

Recommended starting point:

```text
7B-14B GGUF model
Q4 or Q5 quantization
```

---

# 14. CPU + GPU Hybrid Inference

If a model does not fit entirely into 8 GB of VRAM, `llama.cpp` can split work between the GPU and CPU.

```text
Large GGUF Model
       |
       +-- GPU Layers
       |      RTX 4060
       |      8 GB VRAM
       |
       +-- CPU Layers
              Intel i7
              64 GB RAM
```

Example:

```bash
./build/bin/llama-cli \
    -m ~/models/large-model.gguf \
    -cnv \
    -ngl 20
```

---

# 15. Check Which GPU Layers Fit

Start with:

```bash
-ngl 999
```

Monitor:

```bash
watch -n 1 nvidia-smi
```

If the GPU runs out of memory, reduce the number of layers:

```text
-ngl 40
-ngl 30
-ngl 20
```

The optimal value depends on:

- Model architecture
- Model size
- Quantization
- Context size
- Other GPU memory usage

---

# 16. Recommended Development Workflow

Start the API server:

```bash
cd ~/llama.cpp

./build/bin/llama-server \
    -m ~/models/model.gguf \
    -ngl 999 \
    --host 127.0.0.1 \
    --port 8080
```

Monitor the GPU:

```bash
watch -n 1 nvidia-smi
```

Your applications can then communicate with:

```text
http://localhost:8080
```

Architecture:

```text
Application
    |
    | HTTP API
    v
llama-server
    |
    v
CUDA
    |
    v
RTX 4060 GPU
    |
    +-- GPU Memory
    |
    +-- System RAM
```

---

# Useful Commands

Build llama.cpp:

```bash
cmake -B build -DGGML_CUDA=ON -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release -j$(nproc)
```

Run a model:

```bash
./build/bin/llama-cli -m ~/models/model.gguf -cnv -ngl 999
```

Start API server:

```bash
./build/bin/llama-server \
    -m ~/models/model.gguf \
    -ngl 999 \
    --port 8080
```

Monitor GPU:

```bash
watch -n 1 nvidia-smi
```

---

# Next Steps

1. Download a 7B or 14B GGUF model.
2. Benchmark CPU vs GPU inference.
3. Configure `llama-server` as a local API.
4. Add vision-language models for image analysis.
5. Add speech recognition using `whisper.cpp`.
6. Build a local multimodal AI pipeline.

# Interactive console/chat session
cd ~/workspace/llama/llama.cpp/build/bin
./llama-cli \
  -m ../../../models/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf \
  -ngl 10 \
  -c 8192 \
  --reasoning on

# Coding Server
cd ~/workspace/llama/llama.cpp/build/bin
./llama-server \
  -m ../../../models/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf \
  -ngl 10 \
  -c 16384 \
  --reasoning on \
  --reasoning-effort high \
  --host 127.0.0.1 \
  --port 8080

# General Server
cd ~/workspace/llama/llama.cpp/build/bin
./llama-server \
  -m ../../../models/Qwen2.5-32B-Instruct-Q4_K_M.gguf \
  -ngl 10 \
  -c 16384 \
  --reasoning on \
  --reasoning-effort high \
  --host 127.0.0.1 \
  --port 8080
