<div align="center">

[![Đọc bằng tiếng Việt](https://img.shields.io/badge/Lang-Tiếng%20Việt-red?style=for-the-badge&logo=google-translate&logoColor=white)](./README.vi.md)

[![OpenClaw](https://img.shields.io/badge/OpenClaw-2026.3.8-E63946?style=for-the-badge&logo=openai&logoColor=white)](https://openclaw.ai)
[![Ollama](https://img.shields.io/badge/Ollama-Local_Models-black?style=for-the-badge&logo=ollama&logoColor=white)](https://ollama.ai)
[![Docker](https://img.shields.io/badge/Docker-Engine-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![Node.js](https://img.shields.io/badge/Node.js-22.x-339933?style=for-the-badge&logo=nodedotjs&logoColor=white)](https://nodejs.org/)

![Status](https://img.shields.io/badge/Status-Stable-success?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)
![Environment](https://img.shields.io/badge/Environment-Local%20%7C%20AI-purple?style=flat-square)

# 🦞 OpenClaw Docker Setup

**Premium Local AI Gateway Infrastructure**
_Fully Containerized - Privacy First - Instant Telegram Integration_

[Official OpenClaw](https://openclaw.ai) | [Troubleshooting Guide](./docs/troubleshooting-openclaw-docker.md) | Report Bug (TODO)

</div>

---

## 🌟 Introduction

**OpenClaw Docker Setup** is a robust, production-ready environment designed to run the open-source OpenClaw AI Gateway entirely on your local machine. Built with an **AI-First Mindset**, it securely bridges local LLMs (via Ollama) with external messaging platforms like Telegram, providing a seamless chat interface without relying on cloud APIs.

### ✨ Key Features

| Feature                 | Description                                               | Tech               |
| :---------------------- | :-------------------------------------------------------- | :----------------- |
| 🐳 **Zero-Friction**    | Single command deployment for the entire stack.           | `Docker Compose`   |
| 🧠 **Local Processing** | 100% private inference using local Llama3 & Qwen models.  | `Ollama`           |
| 🔧 **Pre-Optimized**    | Safe memory bounds and pre-patched IPv6 DNS networking.   | `Node.js 22`       |
| 📱 **Instant Comms**    | Out-of-the-box integration for instant Telegram chatbots. | `OpenClaw CLI`     |
| 🎛️ **Web Dashboard**    | Built-in UI to manage agents, sessions, and telemetry.    | `OpenClaw Gateway` |

---

## 🏗️ Architecture

```mermaid
graph TD
    User[Telegram User] <-->|Chat| Bot[Telegram API]
    Bot <-->|Webhook/Polling| Gateway[OpenClaw Gateway :18790]

    subgraph Docker Internal Network
        Gateway <-->|Implicit Registration| CLI[OpenClaw CLI]
        Gateway <-->|HTTP Fetch| Ollama[Ollama Server :11434]
    end

    Ollama -->|Load| Mem[Local GPU / VRAM]

    Admin[Local Admin] -->|Manage| UI[Web Dashboard :18790]
    UI <-->|Auth Token| Gateway
```

### 💡 Engineering Decisions

- **Explicit Provider Registration**: Bypassed OpenClaw's implicit model auto-discovery (which filters models lacking `tools` capability metadata). We directly map our known models in `openclaw.json` to guarantee connection.
- **VRAM Safeguards**: Llama 3.2 3B requests 128k context windows by default, requiring ~13.6 GiB RAM. We strictly limited `contextWindow` to `16k` in the configuration, fitting easily onto standard developer machines while satisfying OpenClaw's minimums.
- **Node.js IPv6 Patch**: Injected `NODE_OPTIONS=--dns-result-order=ipv4first` to prevent fatal `fetch 500` errors when the Gateway container attempts to resolve the `ollama` Docker hostname in Node 22+.
- **Persistent Storage Mapping**: Mapped `/home/node/.openclaw` instead of `/home/user` to ensure configurations and SQLite databases sync perfectly between the Gateway and CLI containers.

---

## 🚀 Quick Start

### 1️⃣ Prerequisites

- **Docker Engine** & **Docker Compose**
- **Nvidia GPU Toolkit** (Recommended for Ollama acceleration)
- Output Port Check: Ensure `11434` and `18790` are free.

### 2️⃣ Setup Repository

```bash
# Clone project
git clone https://github.com/MangBao/openclaw-setup-docker.git
cd openclaw-setup-docker
```

### 3️⃣ Configure Environment

Copy and initialize constraints:

```bash
cp .env.example .env
cp config/openclaw.example.json config/openclaw.json

# (Required) Edit .env to add your TELEGRAM_BOT_TOKEN
nano .env
```

### 4️⃣ Start the Engine

```bash
docker compose up -d
```

Check status via `docker compose ps` to ensure both `ollama` and `openclaw-gateway` report `healthy`.

### 5️⃣ Pair & Connect

Pair your Telegram bot with your newly minted gateway:

```bash
docker compose exec openclaw-cli openclaw pairing approve telegram <YOUR_PAIRING_CODE>
```

Open [http://127.0.0.1:18790](http://127.0.0.1:18790) in your browser to access the Gateway Dashboard.

---

## 🛠️ Tech Stack Details

| Component         | Tech                                                                                             | Version    |
| :---------------- | :----------------------------------------------------------------------------------------------- | :--------- |
| **Gateway**       | ![OpenClaw](https://img.shields.io/badge/OpenClaw-000000?logo=openai&logoColor=white)            | `2026.3.8` |
| **Inference/LLM** | ![Ollama](https://img.shields.io/badge/Ollama-111111?logo=ollama&logoColor=white)                | `Latest`   |
| **Base Model 1**  | ![Meta](https://img.shields.io/badge/Meta_Llama_3.2-0467DF?logo=meta&logoColor=white)            | `3b`       |
| **Base Model 2**  | ![Qwen](https://img.shields.io/badge/Alibaba_Qwen_2.5-6132D9?logo=alibabadotcom&logoColor=white) | `1.5b`     |
| **Container**     | ![Docker](https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white)                | `v25+`     |
| **Runtime**       | ![Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white)           | `22.x`     |

---

## 🤝 Contributing

1. Fork the project
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

<div align="center">
  <p>Made with ❤️ by <a href="https://github.com/MangBao"><b>MangBao</b></a></p>
</div>
