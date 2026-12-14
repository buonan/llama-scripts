# `llama` – Lightweight LLaMA CPP Launcher & Utilities

## Overview
This repository contains a minimal, **single‑script** launcher for running any LLaMA‑cpp model on an NVIDIA GPU.  The launcher automatically:

* Detects the model type (MoE, Dense, 7B/8B, 12B/14B, 30B/32B/35B, etc.)
* Configures GPU‑layer count (`-ngl`), context size, batch size, KV‑cache, threads, and optional CPU‑MoE.
* Starts `llama-server` with the proper command line arguments.

Additional helper scripts are included for building the binary, cleaning temporary data, and running with MCP support.

---

## Quick start

```bash
# 1. Build LLaMA‑cpp with CUDA
./build-llama-cpp.sh

# 2. Run the chosen model (defaults to Qwen3.6‑35B‑A3B‑UD‑Q4_K_M.gguf)
./launch-llama.sh

# 3. Or specify a different model / GPU layers
NGL_VAL=40 LLM=Qwen2.5-14B-Instruct-Q4_K_M.gguf ./launch-llama.sh
```

The script prints a concise configuration summary before launching `llama-server`.

---

## Files

| File | Purpose |
|------|---------|
| `build-llama-cpp.sh` | Pulls the latest `llama.cpp`, builds with CUDA, and places binaries in `llama.cpp/build/bin`. |
| `launch-llama.sh` | Unified launcher – auto‑detects model, configures flags, and executes `llama-server`. |
| `start-llama-server-mcp.sh` | Launches `llama-server` with MCP (read‑file) support. |
| `clear-llama.sh` | Sends a POST request to erase the server’s current slot. |
| `clean-continue.sh` | Removes Continue workspace data (`~/.continue/*`). |
| `test.sh` | Small harness that iterates over GPU‑layer values to test stability. |
| `README*` | Documentation (this file). |
| `.env*` | Environment files (user‑specific). |

---

## Configuration Options (environment variables)

| Variable | Default | Effect |
|----------|---------|--------|
| `LLM` | `Qwen3.6-35B-A3B-UD-Q4_K_M.gguf` | Model file name (relative to `~/workspace/ai/models/`). |
| `PORT` | `8080` | Server port. |
| `NGL_VAL` / `NGL` | `12` | Number of GPU layers to keep on‑GPU. The script overrides this for known models. |
| `THREADS` | `12` | CPU thread count for `llama.cpp`. |
| `N_CPU_MOE` | `0` | Number of CPU MoE experts (only relevant for MoE models). |
| `EXTRA_ARGS` | *none* | Additional arguments to append to `llama-server`. |

---

## Example Use Cases

### 1. Run a 30‑B model with full GPU offload

```bash
NGL_VAL=99 LLM=Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf ./launch-llama.sh
```

### 2. Quick test of GPU‑layer limits

```bash
./test.sh
```

(Iterates over 36–40 GPU layers.)

### 3. Start with MCP read‑file support

```bash
./start-llama-server-mcp.sh
```

---

## Notes

* The launcher assumes the binary resides at `~/workspace/ai/llama/llama.cpp/build/bin/llama-server`.
* All paths are relative to `~/workspace/ai`.
* If you change the model directory or binary location, adjust the `-m` and `cd` commands in `launch-llama.sh` accordingly.
* The script uses `set -euo pipefail` for safety – any failure aborts the launch.

---

Happy modeling! 🚀