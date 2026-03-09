#!/usr/bin/env bash

echo "🦞 ClawBot — Health Check"
echo "════════════════════════════════════════════"
echo ""

# Load .env nếu có
if [ -f .env ]; then
  while IFS='=' read -r key value; do
    [[ -z "$key" || "$key" =~ ^# ]] && continue
    export "$key=$value"
  done < .env
fi

PORT=${OPENCLAW_PORT:-18789}
PASS=0
FAIL=0

check() {
  local label="$1"
  local result="$2"
  if [ "$result" -eq 0 ]; then
    echo "  ✅ $label"
    PASS=$((PASS + 1))
  else
    echo "  ❌ $label"
    FAIL=$((FAIL + 1))
  fi
}

# 1. Docker
echo "🐳 Docker"
docker info > /dev/null 2>&1
check "Docker daemon is running" $?

docker compose version > /dev/null 2>&1
check "Docker Compose is available" $?
echo ""

# 2. Containers
echo "📦 Containers"
docker compose ps --services --filter "status=running" | grep -q ollama 2>/dev/null
check "Ollama container is running" $?

docker compose ps --services --filter "status=running" | grep -q openclaw-gateway 2>/dev/null
check "OpenClaw Gateway container is running" $?
echo ""

# 3. Ollama Models
echo "🤖 Ollama Models"
docker compose exec -T ollama ollama list 2>/dev/null | grep -q "llama3.2:3b"
check "llama3.2:3b model is loaded" $?

docker compose exec -T ollama ollama list 2>/dev/null | grep -q "qwen2.5-coder:1.5b"
check "qwen2.5-coder:1.5b model is loaded" $?
echo ""

# 4. GPU
echo "🎮 GPU"
docker compose exec -T ollama nvidia-smi > /dev/null 2>&1
check "NVIDIA GPU is accessible in Ollama container" $?
echo ""

# 5. Gateway Health
echo "🌐 Gateway"
curl -s http://localhost:$PORT/health > /dev/null 2>&1
check "Gateway health endpoint (http://localhost:$PORT/health)" $?
echo ""

# Summary
echo "════════════════════════════════════════════"
echo "  Results: ✅ $PASS passed, ❌ $FAIL failed"
echo "════════════════════════════════════════════"

if [ "$FAIL" -gt 0 ]; then
  echo ""
  echo "💡 Xem logs để debug:"
  echo "   docker compose logs -f ollama"
  echo "   docker compose logs -f openclaw-gateway"
  exit 1
fi
