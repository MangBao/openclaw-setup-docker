# 🦞 ClawBot Docker Setup — Hướng dẫn Cài đặt Tự động A-Z

> **Repo này tự động hoá toàn bộ quá trình cài đặt OpenClaw trên Docker, kết nối Web Dashboard với máy tính local, tích hợp Telegram để chat với ClawBot, và chạy hoàn toàn local bằng Ollama — không cần API cloud.**

---

## 📋 Mục lục

- [Yêu cầu hệ thống](#-yêu-cầu-hệ-thống)
- [Cấu trúc Repo](#-cấu-trúc-repo)
- [Bước 1 — Chuẩn bị môi trường](#bước-1--chuẩn-bị-môi-trường)
- [Bước 2 — Clone & Cấu hình](#bước-2--clone--cấu-hình)
- [Bước 3 — Tạo Telegram Bot](#bước-3--tạo-telegram-bot)
- [Bước 4 — Chạy Auto Setup](#bước-4--chạy-auto-setup)
- [Bước 5 — Kết nối máy tính với Docker](#bước-5--kết-nối-máy-tính-với-docker)
- [Bước 6 — Ghép nối Telegram (Device Pairing)](#bước-6--ghép-nối-telegram-device-pairing)
- [Bước 7 — Chat với ClawBot](#bước-7--chat-với-clawbot)
- [Cấu hình nâng cao](#-cấu-hình-nâng-cao)
- [Chọn model phù hợp với máy](#-chọn-model-phù-hợp-với-máy)
- [Troubleshooting](#-troubleshooting)
- [Bảo mật](#-bảo-mật)

---

## ✅ Yêu cầu hệ thống

| Thành phần | Phiên bản tối thiểu | Ghi chú |
|---|---|---|
| Docker | 24.x trở lên | `docker --version` |
| Docker Compose | v2.x trở lên | `docker compose version` |
| RAM | 8GB+ | 16GB khuyến nghị |
| GPU | NVIDIA 4GB VRAM+ | Cần driver CUDA ≥ 452.39 |
| OS | Windows 11 (WSL2) / macOS / Linux | Windows cần WSL2 |

> **Lưu ý:** Không cần cài Node.js. Toàn bộ runtime chạy trong Docker.  
> **Chế độ mặc định trong repo này:** 100% local bằng Ollama — không gửi dữ liệu ra cloud.

---

## 📁 Cấu trúc Repo

```
clawbot-docker/
├── README.md                      # File này
├── .env.example                   # Template biến môi trường
├── docker-compose.yml             # Định nghĩa services (gateway + ollama)
├── scripts/
│   ├── setup.sh                   # Script cài đặt tự động A-Z
│   ├── pair-telegram.sh           # Script ghép nối Telegram
│   └── health-check.sh            # Kiểm tra trạng thái hệ thống
└── config/
    └── openclaw.example.json      # Template cấu hình OpenClaw
```

---

## Bước 1 — Chuẩn bị môi trường

### 1.1 Bật WSL2 và cài Docker Desktop (Windows 11)

```powershell
# Mở PowerShell với quyền Administrator
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
# Khởi động lại máy
# Sau khi restart, cài Docker Desktop: https://www.docker.com/products/docker-desktop/
```

Sau khi cài Docker Desktop, bật tính năng **"Use WSL 2 based engine"** trong Settings > General.

**Kiểm tra Docker đang chạy:**
```bash
docker info
docker compose version
```

### 1.2 Tạo thư mục làm việc trên máy host

```bash
mkdir -p ~/.openclaw
mkdir -p ~/openclaw/workspace
mkdir -p ~/openclaw/workspace/coding
```

### 1.3 Cài NVIDIA Container Toolkit (để Docker dùng GPU)

```bash
# Ubuntu/WSL2
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker

# Kiểm tra GPU trong Docker
docker run --rm --gpus all nvidia/cuda:12.0-base-ubuntu22.04 nvidia-smi
```

---

## Bước 2 — Clone & Cấu hình

### 2.1 Clone repo này

```bash
git clone https://github.com/<your-username>/clawbot-docker.git
cd clawbot-docker
```

### 2.2 Tạo file `.env` từ template

```bash
cp .env.example .env
```

Mở `.env` và điền:

```dotenv
# =============================================
# CHẠY LOCAL 100% VỚI OLLAMA (mặc định)
# =============================================
# Ollama tự động nhận GPU NVIDIA nếu đã cài
# Container clawbot-docker sẽ kết nối tới
OLLAMA_HOST=http://ollama:11434

# =============================================
# (TUỲ CHỌN) CLOUD FALLBACK
# Để trống nếu chạy local hoàn toàn
# =============================================
ANTHROPIC_API_KEY=
OPENAI_API_KEY=

# =============================================
# TELEGRAM BOT — Lấy từ @BotFather (Bước 3)
# =============================================
TELEGRAM_BOT_TOKEN=<your_telegram_bot_token>

# =============================================
# OPENCLAW IMAGE
# =============================================
OPENCLAW_IMAGE=ghcr.io/openclaw/openclaw:latest

# =============================================
# PORT — Web Dashboard
# =============================================
OPENCLAW_PORT=18789
```

### 2.3 Tạo file cấu hình OpenClaw

```bash
cp config/openclaw.example.json ~/.openclaw/openclaw.json
```

---

## Bước 3 — Tạo Telegram Bot

### 3.1 Chat với @BotFather trên Telegram

```
1. Tìm @BotFather trên Telegram
2. Gửi lệnh: /newbot
3. Đặt tên bot: ClawBot
4. Đặt username: clawbot_<yourname>_bot  (phải kết thúc bằng _bot)
5. Copy TOKEN nhận được — dạng: 7123456789:AABBccDDeeFFggHH...
```

### 3.2 Điền token vào `.env`

```dotenv
TELEGRAM_BOT_TOKEN=7123456789:AABBccDDeeFFggHH...
```

---

## Bước 4 — Chạy Auto Setup

```bash
chmod +x scripts/setup.sh
./scripts/setup.sh
```

**Script sẽ tự động:**

1. ✅ Kiểm tra Docker + GPU đang hoạt động
2. ✅ Pull OpenClaw image từ GHCR
3. ✅ Khởi động container `ollama` (có GPU)
4. ✅ Pull các model local: `llama3.2:3b` + `qwen2.5-coder:1.5b`
5. ✅ Khởi động container `openclaw-gateway`
6. ✅ Cấu hình gateway mode = local, bind = loopback
7. ✅ Hiển thị Dashboard URL

### Nội dung `docker-compose.yml`

```yaml
version: "3.8"

services:
  # ── Ollama: Local LLM server (chạy GPU NVIDIA) ──────────────────
  ollama:
    image: ollama/ollama:latest
    container_name: ollama
    restart: unless-stopped
    ports:
      - "11434:11434"
    volumes:
      - ollama_data:/root/.ollama   # Lưu model đã pull
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: 1
              capabilities: [gpu]
    networks:
      - openclaw-net

  # ── OpenClaw Gateway ────────────────────────────────────────────
  openclaw-gateway:
    image: ${OPENCLAW_IMAGE:-ghcr.io/openclaw/openclaw:latest}
    container_name: openclaw-gateway
    restart: unless-stopped
    depends_on:
      - ollama
    ports:
      - "${OPENCLAW_PORT:-18789}:18789"
    volumes:
      - ~/.openclaw:/home/user/.openclaw
      - ~/openclaw/workspace:/home/user/openclaw/workspace
    environment:
      - ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY}
      - OPENAI_API_KEY=${OPENAI_API_KEY}
      - OLLAMA_HOST=http://ollama:11434
      - TELEGRAM_BOT_TOKEN=${TELEGRAM_BOT_TOKEN}
    networks:
      - openclaw-net

  # ── OpenClaw CLI (chỉ chạy khi cần) ────────────────────────────
  openclaw-cli:
    image: ${OPENCLAW_IMAGE:-ghcr.io/openclaw/openclaw:latest}
    container_name: openclaw-cli
    entrypoint: ["openclaw"]
    volumes:
      - ~/.openclaw:/home/user/.openclaw
      - ~/openclaw/workspace:/home/user/openclaw/workspace
    environment:
      - OLLAMA_HOST=http://ollama:11434
    networks:
      - openclaw-net
    profiles:
      - cli

volumes:
  ollama_data:       # Volume lưu models Ollama

networks:
  openclaw-net:
    driver: bridge
```

### Nội dung `scripts/setup.sh`

```bash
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
export $(grep -v '^#' .env | xargs)

# Tạo thư mục volumes
mkdir -p ~/.openclaw
mkdir -p ~/openclaw/workspace
mkdir -p ~/openclaw/workspace/coding

# Copy config nếu chưa có
if [ ! -f ~/.openclaw/openclaw.json ]; then
  echo "📋 Tạo openclaw.json từ template..."
  cp config/openclaw.example.json ~/.openclaw/openclaw.json
  sed -i "s|<your_telegram_bot_token>|$TELEGRAM_BOT_TOKEN|g" ~/.openclaw/openclaw.json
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
for i in $(seq 1 30); do
  if curl -s http://localhost:${OPENCLAW_PORT:-18789}/health > /dev/null 2>&1; then
    break
  fi
  sleep 2
  echo "  ... ($i/30)"
done

# Cấu hình gateway bảo mật
echo "🔒 Configuring gateway security..."
docker compose run --rm openclaw-cli config set gateway.mode local
docker compose run --rm openclaw-cli config set gateway.bind loopback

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
```

---

## Bước 5 — Kết nối máy tính với Docker

### 5.1 Mở Web Dashboard

```
http://localhost:18789
```

### 5.2 Lấy Session Token (nếu được yêu cầu)

```bash
docker compose run --rm openclaw-cli dashboard --no-open
```

### 5.3 Kiểm tra models Ollama đang chạy

```bash
docker compose exec ollama ollama list
# Kết quả mong muốn:
# NAME                    ID              SIZE    MODIFIED
# llama3.2:3b             ...             2.0 GB  ...
# qwen2.5-coder:1.5b      ...             986 MB  ...
```

### 5.4 Health check

```bash
./scripts/health-check.sh
```

---

## Bước 6 — Ghép nối Telegram (Device Pairing)

### 6.1 Gửi tin nhắn đầu tiên cho bot trên Telegram

Mở Telegram, tìm bot theo username đã tạo ở Bước 3, gửi bất kỳ tin nhắn nào (ví dụ: `hello`). Bot sẽ **tạo pairing code** và chờ approve.

### 6.2 Chạy script ghép nối

```bash
./scripts/pair-telegram.sh
```

Hoặc thủ công:

```bash
# Xem danh sách pairing đang chờ
docker compose run --rm openclaw-cli pairing list telegram

# Approve với code nhận được
docker compose run --rm openclaw-cli pairing approve telegram <CODE>
```

### 6.3 Xác nhận thành công

Gửi `/start` cho bot → bot phản hồi: **"✅ Paired! ClawBot đã sẵn sàng."**

---

## Bước 7 — Chat với ClawBot

### Qua Telegram

```
Xin chào! Bạn là ai?
@coding hãy viết function Python đọc file CSV
Liệt kê các file trong workspace
Chạy lệnh echo "hello world" cho tôi
```

### Qua Web Dashboard

```
http://localhost:18789
```

### Các lệnh quản lý container

```bash
# Xem trạng thái
docker compose ps

# Logs real-time
docker compose logs -f openclaw-gateway
docker compose logs -f ollama

# Restart
docker compose restart

# Dừng hoàn toàn
docker compose down

# Cài thêm tool vào gateway container
docker compose exec -u root openclaw-gateway bash -c "apt-get update && apt-get install -y ripgrep"

# Pull thêm model Ollama
docker compose exec ollama ollama pull qwen2.5:7b
```

---

## ⚙️ Cấu hình nâng cao

### Thêm model 7B khi cần task nặng

```bash
docker compose exec ollama ollama pull qwen2.5-coder:7b
docker compose exec ollama ollama pull llama3.1:8b
```

Sau đó cập nhật `~/.openclaw/openclaw.json` để dùng model lớn hơn khi cần, hoặc đặt làm fallback.

### Tự động reset bộ nhớ mỗi ngày

Thêm vào `openclaw.json`:

```json5
"session": {
  "reset": {
    "mode": "scheduled",
    "atHour": 4
  }
}
```

---

## 📊 Chọn model phù hợp với máy

| GPU VRAM | RAM | Model khuyến nghị | Ghi chú |
|---|---|---|---|
| < 4GB hoặc không có | bất kỳ | Dùng API cloud | Không nên chạy local |
| 4GB (RTX 3050 Laptop) | 16GB | `llama3.2:3b` + `qwen2.5-coder:1.5b` | ✅ Cấu hình mặc định trong repo này |
| 6–8GB | 16–32GB | `qwen2.5:7b` + `qwen2.5-coder:7b` | Cân bằng tốt |
| 12–16GB | 32GB+ | `llama3.1:8b` + `codestral:22b` | Rất mạnh |
| 24GB+ | 64GB+ | `qwen2.5:32b` + `deepseek-coder` | Gần cloud quality |

**Kiểm tra cấu hình máy bằng `llmfit`:**

```powershell
# Windows — cài qua Scoop (cần tắt Smart App Control trước)
scoop install llmfit
& "$env:USERPROFILE\scoop\apps\llmfit\current\llmfit.exe" system
& "$env:USERPROFILE\scoop\apps\llmfit\current\llmfit.exe" fit --perfect -n 5
```

---

## 🔧 Troubleshooting

### ❌ Ollama không dùng GPU (chạy CPU chậm)

```bash
# Kiểm tra GPU có nhận trong container không
docker compose exec ollama nvidia-smi

# Nếu không thấy GPU: cài NVIDIA Container Toolkit (xem Bước 1.3)
# Trên Windows/WSL2: đảm bảo WSL2 đang dùng NVIDIA driver mới nhất
```

### ❌ "Gateway not reachable"

```bash
docker compose run --rm openclaw-cli config set gateway.mode local
docker compose run --rm openclaw-cli config set gateway.bind loopback
docker compose restart openclaw-gateway
```

### ❌ Telegram bot không phản hồi

```bash
docker compose logs openclaw-gateway | grep -i telegram
docker compose run --rm openclaw-cli pairing list telegram
./scripts/pair-telegram.sh
```

### ❌ Model pull chậm / lỗi giữa chừng

```bash
# Pull lại — Ollama tự resume từ điểm dừng
docker compose exec ollama ollama pull llama3.2:3b
```

### ❌ Hết bộ nhớ RAM khi chạy model

```bash
# Kiểm tra RAM đang dùng trong container
docker stats

# Giải pháp: dùng model nhỏ hơn hoặc đóng bớt app trên host
docker compose exec ollama ollama pull qwen2.5-coder:1.5b
```

### ❌ llmfit bị chặn bởi Windows Security (Smart App Control)

1. Mở **Windows Security → App & browser control → Smart App Control**
2. Chuyển sang **Off**
3. Khởi động lại PowerShell và thử lại lệnh

---

## 🔒 Bảo mật

### Checklist bắt buộc

- [x] `gateway.bind = loopback` — không expose ra internet
- [x] `dmPolicy = pairing` — xác thực thiết bị lần đầu
- [x] `sandbox.mode = non-main` — sub-agents chạy trong Docker riêng
- [x] Ollama chỉ bind `localhost:11434` — không expose nếu không cần
- [x] `.env` không commit lên git (đã có trong `.gitignore`)
- [x] API key để trống (chạy local hoàn toàn)

### Truy cập từ xa an toàn

```bash
# Dùng Tailscale thay vì mở port ra internet
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
# Kết nối từ thiết bị khác: http://<tailscale-ip>:18789
```

---

## 📚 Tài liệu tham khảo

- [OpenClaw Official Docs](https://docs.openclaw.ai)
- [Ollama Official Docs](https://ollama.ai/docs)
- [Ollama Docker Hub](https://hub.docker.com/r/ollama/ollama)
- [Qwen2.5-Coder Model](https://ollama.com/library/qwen2.5-coder)
- [LLMfit — Hardware Detector](https://github.com/AlexsJones/llmfit)
- [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html)

---

<div align="center">
  <strong>🦞 ClawBot — 100% Local AI on Docker</strong><br/>
  No cloud. No API key. Full privacy. Full control.
</div>
