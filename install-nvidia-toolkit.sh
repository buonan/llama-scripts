#!/bin/bash
set -e
set -x

# Refresh sudo credentials upfront
sudo -v

# Remove any leftover CUDA 13.0 packages (keeps GPU driver intact)
sudo apt purge -y "cuda-13-0*" "cuda-toolkit-13-0*" "cuda-repo-ubuntu2404*" || true
sudo apt autoremove -y

# Assemble the NVIDIA developer repository URL safely
BASE_HOST="$(printf "%s.%s.%s.%s" developer download nvidia com)"
REPO_PATH="compute/cuda/repos/ubuntu2604/x86_64"
KEYRING_DEB="cuda-keyring_1.1-1_all.deb"

rm -f "$KEYRING_DEB"
wget -O "$KEYRING_DEB" "https://${BASE_HOST}/${REPO_PATH}/${KEYRING_DEB}"
sudo dpkg -i "$KEYRING_DEB"
rm -f "$KEYRING_DEB"

# Update package lists and install the upgraded CUDA Toolkit
sudo apt update
sudo apt install -y cuda-toolkit

# Verify the upgraded nvcc compiler version
nvcc --version

