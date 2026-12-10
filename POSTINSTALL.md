## Post-installation steps

1. **Sign in via Cloudron SSO**
   Access to Nodecode's web UI is protected by Cloudron `proxyAuth`. Opening the app URL authenticates through your Cloudron account and connects directly to the running gateway.

2. **Configure a model provider**
   Open **Settings -> Config** in the web UI (or edit `/app/data/home/config.jsonc` via Cloudron File Manager) to add your API key for [Nodecode Cyber v1](https://nodecode.ai/cyber), Anthropic, OpenAI, Google, or a custom OpenAI-compatible provider.

3. **Enable channels and cells**
   Open **Settings -> Cells** to turn on Discord, Telegram, Slack, MCP, cron, or board cells. Optional environment variables can be placed in `/app/data/env.sh`.

4. **Operator token**
   The container generates a random 32-byte hex operator token on first start at `/app/data/.secrets/operator-token` (mode `0600`) for internal gateway auth.
