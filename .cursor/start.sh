#!/usr/bin/env bash
# Per-boot runtime startup for the Okto Menu app.
# Brings up the Docker daemon (fuse-overlayfs), the local Supabase stack, writes
# .env.local for the Next.js browser client, and ensures an owner login exists.
# The Next.js dev server itself runs as a terminal (see environment.json).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

echo "[start] Ensuring Docker daemon is running..."
if ! docker info >/dev/null 2>&1; then
  sudo bash -c 'nohup dockerd >/tmp/dockerd.log 2>&1 &'
  for i in $(seq 1 30); do
    if sudo test -S /var/run/docker.sock && sudo docker info >/dev/null 2>&1; then break; fi
    sleep 1
  done
fi
# Allow non-root use of the docker socket for this session.
sudo chmod 666 /var/run/docker.sock

echo "[start] Enabling inter-container networking (nested-container fix)..."
# Docker-in-Docker: same-bridge container traffic is otherwise dropped by the
# host's bridge netfilter hooks. Let bridged frames bypass iptables.
sudo sysctl -w net.bridge.bridge-nf-call-iptables=0 >/dev/null 2>&1 || true
sudo sysctl -w net.bridge.bridge-nf-call-ip6tables=0 >/dev/null 2>&1 || true

echo "[start] Starting local Supabase stack (applies migrations + seed)..."
# supabase start is idempotent: it no-ops if the stack is already running.
supabase start

echo "[start] Writing .env.local for the Next.js client..."
STATUS_JSON="$(supabase status -o json)"
API_URL="$(node -e 'let d=JSON.parse(require("fs").readFileSync(0));process.stdout.write(d.API_URL||"")' <<<"$STATUS_JSON")"
ANON_KEY="$(node -e 'let d=JSON.parse(require("fs").readFileSync(0));process.stdout.write(d.ANON_KEY||"")' <<<"$STATUS_JSON")"
cat > "$REPO_DIR/.env.local" <<EOF
NEXT_PUBLIC_SUPABASE_URL=$API_URL
NEXT_PUBLIC_SUPABASE_ANON_KEY=$ANON_KEY
EOF

echo "[start] Ensuring owner login exists (owner@okto.rs / okto12345)..."
SERVICE_KEY="$(node -e 'let d=JSON.parse(require("fs").readFileSync(0));process.stdout.write(d.SERVICE_ROLE_KEY||"")' <<<"$STATUS_JSON")"
curl -sS "$API_URL/auth/v1/admin/users" \
  -H "apikey: $SERVICE_KEY" -H "Authorization: Bearer $SERVICE_KEY" \
  -H "Content-Type: application/json" \
  -d '{"email":"owner@okto.rs","password":"okto12345","email_confirm":true}' >/dev/null || true

echo "[start] Ready. Supabase Studio: http://127.0.0.1:54323"
