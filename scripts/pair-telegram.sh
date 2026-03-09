#!/usr/bin/env bash
set -e

echo "🦞 ClawBot — Telegram Device Pairing"
echo ""

# Kiểm tra Docker
if ! docker info > /dev/null 2>&1; then
  echo "❌ Docker chưa chạy. Hãy khởi động Docker Desktop trước."
  exit 1
fi

# Kiểm tra container đang chạy
if ! docker compose ps --services --filter "status=running" | grep -q openclaw-gateway; then
  echo "❌ OpenClaw Gateway chưa chạy. Hãy chạy ./scripts/setup.sh trước."
  exit 1
fi

echo "📋 Lấy danh sách pairing requests..."
echo ""
docker compose run --rm openclaw-cli pairing list telegram

echo ""
echo "─────────────────────────────────────────────"
echo ""
read -p "🔑 Nhập pairing code từ Telegram: " PAIRING_CODE

if [ -z "$PAIRING_CODE" ]; then
  echo "❌ Code không được để trống."
  exit 1
fi

echo ""
echo "✅ Approving pairing code: $PAIRING_CODE ..."
docker compose run --rm openclaw-cli pairing approve telegram "$PAIRING_CODE"

echo ""
echo "🎉 Ghép nối thành công!"
echo "👉 Gửi /start cho bot trên Telegram để xác nhận."
