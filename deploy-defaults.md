# Default Deployment, Repository, and Automation Rules

Unless explicitly instructed otherwise, all new web projects and infrastructure setups must follow these defaults.

## 1. Deployment Cloud & Domain (Cloudflare)
- **Default Platform:** Deploy all web services, APIs, static sites, storage, and edge runtimes on **Cloudflare** (Workers, Pages, KV, D1, R2, etc.).
- **Tooling:** Use available Cloudflare integrations—such as connected MCP servers, plugins, or the installed CLI (`wrangler`)—for provisioning resources (KV, D1, R2, Workers, Pages), managing configurations, and running deployments.
- **No Alternative Clouds:** Do not introduce AWS, GCP, Vercel, Netlify, Railway, or other cloud/hosting providers without explicit approval.
- **Domain:** Use subdomains under `yunyun.page` by default instead of purchasing new domains.

## 2. GitHub Repository (`yunyun-page` Organization)
- **Organization:** Create all repositories under the `yunyun-page` GitHub organization (org login: `yunyun-page`, display name: `yunyun.page`).
- **Tooling:** Use available GitHub integrations—such as connected MCP servers, plugins, or the installed CLI (`gh`)—for creating repositories, configuring settings, managing secrets/variables, and triggering or inspecting workflows.
- **Visibility:** Create repositories as **Public** by default.
- **Security:** Because repositories are public by default, never commit secrets, API keys, tokens, account IDs, or `.env` files. Enforce exclusions via `.gitignore`.

## 3. Automation & Secrets (GitHub)
- **CI/CD & Scheduling:** Implement all builds, tests, Cloudflare deployments, and scheduled/cron jobs using **GitHub Actions** (`.github/workflows/`).
- **Secrets & Variables:** Store all secrets and environment variables (e.g., `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, external API keys) in **GitHub Secrets / Variables** (repository or `yunyun-page` organization level), registered via available GitHub tooling (MCP, plugins, or `gh`) when automating setup.
- **No Local-Only Workflows:** Avoid relying on local-only scripts or manual deployments; all workflows must be reproducible via GitHub Actions.
