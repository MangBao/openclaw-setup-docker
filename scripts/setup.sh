#!/usr/bin/env bash
set -e

echo "🦞 ClawBot Docker Setup — Starting (100% Local Mode)..."

# Kiểm tra Docker
if ! docker info > /dev/null 2>&1; then
  echo "❌ Docker chưa chạy. Hãy khởi động Docker Desktop trước."
  exit 1
fi

# Load .env
if [ ! -f .env ]; then
  echo "❌ File .env không tồn tại. Chạy: cp .env.example .env"
  exit 1
fi
while IFS='=' read -r key value; do
  [[ -z "$key" || "$key" =~ ^# ]] && continue
  export "$key=$value"
done < .env

# Tạo thư mục volumes
mkdir -p ~/.openclaw
mkdir -p ~/openclaw/workspace
mkdir -p ~/openclaw/workspace/coding

# Copy config nếu chưa có
if [ ! -f ~/.openclaw/openclaw.json ]; then
  echo "📋 Tạo openclaw.json từ template..."
  cp config/openclaw.example.json ~/.openclaw/openclaw.json
  sed -i "s|\"botToken\": \".*\"|\"botToken\": \"$TELEGRAM_BOT_TOKEN\"|g" ~/.openclaw/openclaw.json
fi

# Pull OpenClaw image
echo "📦 Pulling OpenClaw image..."
docker pull ${OPENCLAW_IMAGE:-ghcr.io/openclaw/openclaw:latest}

# Khởi động Ollama trước
echo "🤖 Starting Ollama (local GPU LLM server)..."
docker compose up -d ollama
sleep 5

# Pull các model local
echo "📥 Pulling local models vào Ollama..."
echo "   → llama3.2:3b   (general + task automation)"
docker compose exec ollama ollama pull llama3.2:3b
echo "   → qwen2.5-coder:1.5b  (coding specialist)"
docker compose exec ollama ollama pull qwen2.5-coder:1.5b

# Khởi động OpenClaw Gateway
echo "🚀 Starting OpenClaw Gateway..."
docker compose up -d openclaw-gateway

# Đợi service sẵn sàng
echo "⏳ Waiting for OpenClaw Gateway..."
HEALTHY=0
for i in $(seq 1 30); do
  if curl -s http://localhost:${OPENCLAW_PORT:-18789}/health > /dev/null 2>&1; then
    HEALTHY=1
    break
  fi
  sleep 2
  echo "  ... ($i/30)"
done

if [ "$HEALTHY" -eq 0 ]; then
  echo "❌ Error: OpenClaw Gateway failed to start on http://localhost:${OPENCLAW_PORT:-18789}/health after 30 attempts."
  echo "👉 Please check logs: docker compose logs openclaw-gateway"
  exit 1
fi

# Cấu hình gateway bảo mật
echo "🔒 Configuring gateway security..."
docker compose run --rm openclaw-cli config set gateway.mode local

echo ""
echo "✅ ClawBot đã sẵn sàng! (Chạy local 100% — không cần cloud)"
echo ""
echo "🤖 Models đang chạy:"
echo "   • llama3.2:3b          → General assistant + task automation"
echo "   • qwen2.5-coder:1.5b   → Coding specialist"
echo ""
echo "🌐 Web Dashboard: http://localhost:${OPENCLAW_PORT:-18789}"
echo ""
echo "👉 Tiếp theo: Ghép nối Telegram:"
echo "   ./scripts/pair-telegram.sh"
