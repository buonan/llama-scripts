#!/bin/bash
set -x

pushd .
cd ~/workspace/ai/llama/llama.cpp
git pull
rm -rf build
cmake -B build -DGGML_CUDA=ON -DBUILD_SHARED_LIBS=OFF -DCMAKE_CUDA_ARCHITECTURES=89
cmake --build build --config Release -j $(nproc)
popd 

