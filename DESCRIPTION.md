[Nodecode](https://nodecode.ai/) is an MIT open-source, self-evolving Common Lisp coding agent runtime built by Foresight Labs (based in the EU). It runs as a single persistent SBCL organism that adapts through live evaluation, cells, skills, and scheduled jobs.

### What this Cloudron package runs

- **Persistent Nodecode gateway + web UI**: Runs `nodecode gateway run` with the bundled `nodecode-web` cell behind Cloudron's `proxyAuth` SSO, giving browser access to live sessions, task boards, files, settings, and cell controls.
- **Zero-loss Cloudron storage**: Keeps `NODECODE_HOME`, SQLite session history, custom cells, config, and workspaces under `/app/data` so Cloudron backups, restores, and updates preserve your organism state.
- **19 shipped cells built in**: Toggle Discord, Telegram, and Slack chat channels, MCP tool servers, cron schedules, task boards, and security cells directly from the web Settings pane.
- **Flexible model providers**: Configure [Nodecode Cyber v1](https://nodecode.ai/cyber) (architectural Zero Data Retention, zero KYC) or bring Anthropic, OpenAI, Google, or any OpenAI-compatible endpoint.

Source code for upstream Nodecode: [github.com/nodecode-ai/nodecode](https://github.com/nodecode-ai/nodecode).
