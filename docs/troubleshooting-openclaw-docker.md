# 🛠 OpenClaw Docker Setup Troubleshooting Guide

During the deployment of OpenClaw (version `2026.3.8`) inside Docker, several environment-specific, schema, and network bugs were encountered. This document logs the problems and their precise solutions for future reference.

---

### 1. 📂 Docker Volume Paths (`/home/user/` vs `/home/node/`)

- **Issue:** The `openclaw-gateway` and `openclaw-cli` services could not communicate (e.g., pairing requests didn't appear). The CLI would write tokens to an ephemeral SQLite database inside the container instead of the mounted volume.
- **Root Cause:** OpenClaw's Node.js image uses the `/home/node/` directory instead of `/home/user/` for the current active user.
- **Solution:** In `docker-compose.yml`, mount the volumes to `/home/node/.openclaw` instead of `/home/user/.openclaw`.

### 2. 🛡 Dashboard `ERR_EMPTY_RESPONSE` & `origin not allowed`

- **Issue:** The Dashboard UI failed to load entirely on port `18789`, and when changed to a new port, it threw CORS "origin not allowed" errors.
- **Root Cause:**
  1. Windows WSL relays or local caches sometimes trap port `18789` silently.
  2. OpenClaw v2026 has a strict `gateway.controlUi.allowedOrigins` policy protecting the web dashboard.
- **Solution:** Remapped the host port to `18790` in `docker-compose.yml` (`18790:18789`). Then, explicitly added `"http://127.0.0.1:18790"` and `"http://localhost:18790"` to the `allowedOrigins` array in `openclaw.json`.

### 3. 🌐 Ollama Discovery: `TypeError: fetch failed` (IPv6 Bug)

- **Issue:** OpenClaw failed to ping the local `ollama` Docker container during startup, throwing `fetch failed` despite `curl` working perfectly.
- **Root Cause:** Node.js 22 (used by the OpenClaw container) prioritizes IPv6 DNS resolution by default, which frequently breaks recursive internal Docker networking loops.
- **Solution:** Injected `NODE_OPTIONS=--dns-result-order=ipv4first` into the `openclaw-gateway` environment variables.

### 4. 🔑 Ollama Authentication Error

- **Issue:** `Ollama requires authentication to be registered as a provider.`
- **Root Cause:** OpenClaw 2026.x enforces that _all_ providers have an API key defined, even local open-source ones that don't mechanically require them.
- **Solution:** Added a dummy variable `OLLAMA_API_KEY=ollama-local` in both `docker-compose.yml` and `.env` to bypass the validation gate.

### 5. 🤖 Ollama "Unknown model" (Tool Capability Filtering)

- **Issue:** Even when successfully connected to Ollama, OpenClaw rejected `llama3.2:3b` and `qwen2.5-coder:1.5b`, throwing "Unknown model".
- **Root Cause:** OpenClaw's _implicit auto-discovery_ mechanically queries `/api/tags` and silently filters out any models that lack explicit `tools` (Function Calling) flags in their Ollama manifests.
- **Solution:** Bypassed auto-discovery by using an _explicit configuration_ in `openclaw.json` (`models.providers.ollama.models`). By manually declaring the models here, we bypass the tool filter entirely.

### 6. 🧠 Ollama "model requires more system memory... than is available"

- **Issue:** Ollama crashed during initialization with an HTTP 500 error reporting that the model requires 13.6 GiB of RAM on a 9 GiB system.
- **Root Cause:** Modern models like Llama 3.2 3B technically declare support for massive context windows (128k tokens). Passing `contextWindow: 131072` to OpenClaw forced Ollama to allocate excessive memory for the KV cache.
- **Solution:** Hardcoded the `contextWindow` limit to `16384` (16k tokens) in `openclaw.json` for all explicit models. This safely fits inside standard memory while actively satisfying OpenClaw's strict minimum requirement of 16,000 tokens per model.
