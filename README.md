# Nodecode for Cloudron

Cloudron Community App package for [Nodecode](https://nodecode.ai/) (`v0.1.23`, MIT) - the self-evolving Common Lisp coding agent gateway with its built-in `/web/` browser interface, task board, MCP support, and Discord/Telegram/Slack channels.

## Install on Cloudron

1. Open your Cloudron dashboard -> **App Store** -> **Add custom app** -> **Community app**.
2. Paste the versions catalog URL:
   ```
   https://raw.githubusercontent.com/ThomShark/nodecode-cloudron/main/CloudronVersions.json
   ```
3. Or install via the Cloudron CLI:
   ```sh
   cloudron install --versions-url https://raw.githubusercontent.com/ThomShark/nodecode-cloudron/main/CloudronVersions.json
   ```

## Architecture

- Base image: `docker.io/cloudron/base:6.0.2` (pinned by digest)
- Upstream release: official MIT `nodecode-4512b74b2-x86_64-linux.tar.gz` (`v0.1.23`), SHA-256 verified at build time
- Runtime layout: strict read-only rootfs; all mutable state under `/app/data/home`, `/app/data/workspace`, `/app/data/.secrets`, `/tmp`, and `/run`
- Auth & proxy: Cloudron `proxyAuth` SSO fronts port `8000`; internal nginx proxies `/healthz`, `/web/`, `/api/`, and `/gateway` WebSockets to `nodecode gateway run` on `127.0.0.1:8080`
- Documentation: [nodecode.ai/docs/gateway](https://nodecode.ai/docs/gateway) · [nodecode.ai/cyber](https://nodecode.ai/cyber)
