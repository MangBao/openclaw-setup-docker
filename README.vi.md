<div align="center">

[![Read in English](https://img.shields.io/badge/Lang-English-blue?style=for-the-badge&logo=google-translate&logoColor=white)](./README.md)

[![OpenClaw](https://img.shields.io/badge/OpenClaw-2026.3.8-E63946?style=for-the-badge&logo=openai&logoColor=white)](https://openclaw.ai)
[![Ollama](https://img.shields.io/badge/Ollama-Local_Models-black?style=for-the-badge&logo=ollama&logoColor=white)](https://ollama.ai)
[![Docker](https://img.shields.io/badge/Docker-Engine-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![Node.js](https://img.shields.io/badge/Node.js-22.x-339933?style=for-the-badge&logo=nodedotjs&logoColor=white)](https://nodejs.org/)

![Status](https://img.shields.io/badge/Status-Stable-success?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)
![Environment](https://img.shields.io/badge/Environment-Local%20%7C%20AI-purple?style=flat-square)

# 🦞 OpenClaw Docker Setup

**Hệ sinh thái AI Gateway Cao cấp chạy hoàn toàn Local**
_Đóng gói Docker - Bảo mật tuyệt đối - Tích hợp Telegram siêu tốc_

[Official OpenClaw](https://openclaw.ai) | [Hướng dẫn Xử lý Lỗi](./docs/troubleshooting-openclaw-docker.md) | Report Bug (TODO)

</div>

---

## 🌟 Giới thiệu tổng quan

**OpenClaw Docker Setup** là một môi trường sẵn sàng cho production (sản phẩm thực tế) được thiết kế để vận hành mã nguồn mở OpenClaw AI Gateway 100% trên máy phát triển của bạn. Được xây dựng với **Tư duy AI-First**, hệ thống là cầu nối bảo mật tuyệt đối kết hợp sức mạnh của Local LLMs (qua Ollama) với các nền tảng nhắn tin bên ngoài như Telegram, mang lại trải nghiệm chat mượt mà không bao giờ gửi dữ liệu lên Cloud API.

### ✨ Các tính năng nổi bật

| Tính năng               | Mô tả                                                    | Công nghệ          |
| :---------------------- | :------------------------------------------------------- | :----------------- |
| 🐳 **Zero-Friction**    | Triển khai toàn bộ tầng hệ thống chỉ bằng một dòng lệnh. | `Docker Compose`   |
| 🧠 **Xử lý Local**      | Suy luận 100% cục bộ bảo mật với model Llama3 & Qwen.    | `Ollama`           |
| 🔧 **Đã Tối ưu hóa**    | Vá khẩn cấp rủi ro RAM/VRAM và lỗi phân giải mạng IPv6.  | `Node.js 22`       |
| 📱 **Kết nối siêu tốc** | Chatbot Telegram tích hợp ngay từ lúc khởi động.         | `OpenClaw CLI`     |
| 🎛️ **Web Dashboard**    | Giao diện quản lý agent, phiên chat, đo lường toàn diện. | `OpenClaw Gateway` |

---

## 🏗️ Cấu trúc hệ thống (Architecture)

```mermaid
graph TD
    User[Người dùng Telegram] <-->|Chat| Bot[Telegram API]
    Bot <-->|Webhook/Polling| Gateway[OpenClaw Gateway :18790]

    subgraph Mạng nội bộ Docker (Docker Internal Network)
        Gateway <-->|Đăng ký ẩn danh| CLI[OpenClaw CLI]
        Gateway <-->|HTTP Fetch| Ollama[Ollama Server :11434]
    end

    Ollama -->|Load dữ liệu| Mem[Card đồ họa (GPU) / VRAM]

    Admin[Quản trị Local] -->|Quản lý UI| UI[Web Dashboard :18790]
    UI <-->|Mã Token| Gateway
```

### 💡 Các Quyết định Kỹ thuật (Engineering Decisions)

- **Cấu hình Model Tường minh (Explicit Provider Registration)**: OpenClaw có cơ chế lọc bỏ thẳng tay các Model không phơi bày tính năng `tools capability` (kể cả khi kết nối khỏe). Chúng tôi đã gạt bỏ tính năng "auto-discovery" ngầm này và map cứng model vào `openclaw.json` để hệ thống không thể từ chối.
- **Bảo vệ VRAM (VRAM Safeguards)**: Mặc định Llama 3.2 3B đòi hỏi bộ khung xử lý (context window) siêu lớn 128k (ngốn khoảng 13.6 GiB VRAM). Thay vì để RAM nổ tung, chúng tôi áp mức khoá cứng `contextWindow: 16k`, vừa nhét trọn vào máy cá nhân, vừa vượt qua điều kiện kiểm duyệt tiêu chuẩn 16,000 token của OpenClaw.
- **Bản vá IPv6 Node.js**: Nhúng trực tiếp cờ mạng `NODE_OPTIONS=--dns-result-order=ipv4first` để chặn đựng lỗi chết người `fetch 500`. Tránh tình trạng Docker NodeJS ưu tiên ping nhầm địa chỉ IPv6 khi gọi sang block chứa Ollama.
- **Đồng bộ Volume Chính xác**: Ánh xạ theo đường dẫn `/home/node/.openclaw` (Đường dẫn riêng của Node image) chứ không phải `/home/user`, từ đó kết nối chung chuẩn xác cơ sở dữ liệu ảo SQLite và các cấu hình API.

---

## 🚀 Hướng dẫn Bắt đầu (Quick Start)

### 1️⃣ Yêu cầu cơ bản

- **Docker Engine** & **Docker Compose**
- **Nvidia GPU Toolkit** (Khuyên dùng mạnh mẽ để chạy Ollama)
- Cổng kết nối (Ports): Kiểm tra máy mình để trống port `11434` và `18790`.

### 2️⃣ Khởi tạo thư mục

```bash
# Clone siêu dự án
git clone https://github.com/MangBao/openclaw-setup-docker.git
cd openclaw-setup-docker
```

### 3️⃣ Cấu hình biến môi trường

Nhân bản các file biến thiết yếu:

```bash
cp .env.example .env
cp config/openclaw.example.json config/openclaw.json

# (Bắt buộc) Edit file .env để dán cái TELEGRAM_BOT_TOKEN của bạn vô
nano .env
```

### 4️⃣ Kích hoạt cỗ máy

```bash
docker compose up -d
```

Gõ `docker compose ps` và hãy chắc chắn container `ollama` & `openclaw-gateway` đã bật đèn xanh (`healthy`).

### 5️⃣ Ghép nối & Sử dụng

Ghép nối Telegram bot của bạn với Gateway:

```bash
docker compose exec openclaw-cli openclaw pairing approve telegram <MÃ_PAIR_CỦA_BẠN>
```

Mở [http://127.0.0.1:18790](http://127.0.0.1:18790) trong trình duyệt Chrome / Edge để chiêm ngưỡng Gateway Dashboard.

---

## 🛠️ Công nghệ sử dụng (Tech Stack Details)

| Vị trí          | Công nghệ                                                                                        | Phiên bản  |
| :-------------- | :----------------------------------------------------------------------------------------------- | :--------- |
| **Gateway**     | ![OpenClaw](https://img.shields.io/badge/OpenClaw-000000?logo=openai&logoColor=white)            | `2026.3.8` |
| **LLM Server**  | ![Ollama](https://img.shields.io/badge/Ollama-111111?logo=ollama&logoColor=white)                | `Latest`   |
| **Model Gốc 1** | ![Meta](https://img.shields.io/badge/Meta_Llama_3.2-0467DF?logo=meta&logoColor=white)            | `3b`       |
| **Model Gốc 2** | ![Qwen](https://img.shields.io/badge/Alibaba_Qwen_2.5-6132D9?logo=alibabadotcom&logoColor=white) | `1.5b`     |
| **Đóng gói**    | ![Docker](https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white)                | `v25+`     |
| **Runtime**     | ![Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white)           | `22.x`     |

---

## 🤝 Đóng góp dự án (Contributing)

1. Fork dự án này
2. Tạo nhánh chức năng của riêng bạn (`git checkout -b feature/ChucNangTuyetVoi`)
3. Commit các đoạn thay đổi (`git commit -m 'Thêm một vài ChucNangTuyetVoi'`)
4. Push mã nguồn lên nhánh đó (`git push origin feature/ChucNangTuyetVoi`)
5. Mở Pull Request

---

<div align="center">
  <p>Được làm ra bằng ❤️ bởi <a href="https://github.com/MangBao"><b>MangBao</b></a></p>
</div>
