#!/usr/bin/env bash
# Idempotent environment setup for the Okto Menu app.
# Installs Docker (for the local Supabase stack), the Supabase CLI, and
# fuse-overlayfs (a nested-container-friendly Docker storage driver), then
# installs Node dependencies. Runtime services are started in start.sh.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "[install] Installing system packages (docker, fuse-overlayfs)..."
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
# fuse-overlayfs post-install may return non-zero on fuse3 setup; the binary is
# what we need, so don't let that abort the whole install.
sudo apt-get install -y -qq docker.io fuse-overlayfs || true
command -v fuse-overlayfs >/dev/null || { echo "fuse-overlayfs missing"; exit 1; }

echo "[install] Installing Supabase CLI..."
if ! command -v supabase >/dev/null 2>&1; then
  ARCH="$(dpkg --print-architecture)"
  URL="$(curl -sS https://api.github.com/repos/supabase/cli/releases/latest \
    | grep -o "https://[^\"]*supabase_[0-9.]*_linux_${ARCH}.deb" | head -1)"
  curl -sSL -o /tmp/supabase.deb "$URL"
  sudo dpkg -i /tmp/supabase.deb
fi
supabase --version

echo "[install] Configuring Docker to use fuse-overlayfs (works in nested containers)..."
sudo mkdir -p /etc/docker
echo '{"storage-driver":"fuse-overlayfs","features":{"containerd-snapshotter":false}}' \
  | sudo tee /etc/docker/daemon.json >/dev/null

echo "[install] Installing Node dependencies..."
cd "$REPO_DIR"
npm ci || npm install

echo "[install] Done."
