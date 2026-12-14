# How to build
https://github.com/leejet/stable-diffusion.cpp/blob/master/docs/build.md

git submodule update --init --recursive
mkdir build && cd build
cmake .. -DSD_CUDA=ON
cmake --build . --config Release

# Download VLM model
 curl -L -O https://huggingface.co/stable-diffusion-v1-5/stable-diffusion-v1-5/resolve/main/v1-5-pruned-emaonly.safetensors

# How generate an image
./bin/sd-cli -m ../models/v1-5-pruned-emaonly.safetensors -p "a lovely cat"

./bin/sd-cli \
  --diffusion-model /home/brian/.cache/huggingface/hub/models--unsloth--Qwen3.6-35B-A3B-GGUF/snapshots/a483e9e6cbd595906af30beda3187c2663a1118c/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf \
  --vae ./models/qwen_image_vae.safetensors \
  --llm ./models/Qwen2.5-VL-7B-Instruct.Q4_K_M.gguf \
  --llm_vision ./models/Qwen2.5-VL-7B-Instruct.mmproj-Q8_0.gguf \
  -p "A detailed photorealistic cat wearing a tiny space helmet"


# How run with optimized memory
cd ./stable-diffusion.cpp
./build/bin/sd-cli \
  --diffusion-model ../models/flux1-dev-q4_k.gguf \
  --vae ../models/ae.safetensors \
  --clip_l ../models/clip_l.safetensors \
  --t5xxl ../models/t5-v1_1-xxl-encoder-Q4_K_M.gguf \
  --cfg-scale 1.0 \
  --sampling-method euler \
  --steps 20 \
  -t 8 \
  -H 1024 -W 1024 \
  --offload-to-cpu \
  --type f16 \
  -p "A vivid workspace with a laptop displaying clean code matrix neon lights style" \
  -o ../outputs/laptop.png

./build/bin/sd-cli \
   --diffusion-model ../models/flux1-dev-q4_k.gguf \
   --vae ../models/ae.safetensors \
   --clip_l ../models/clip_l.safetensors \
   --t5xxl ../models/t5-v1_1-xxl-encoder-Q4_K_M.gguf \
   --cfg-scale 1.0 \
   --sampling-method euler \
   --steps 20 \
   -t 8 \
   -H 512 -W 512 \
   --offload-to-cpu \
   --type q4_0 \
   -p "A vivid workspace with a laptop displaying clean code matrix neon lights style" \
   -o ../outputs/laptop.png

