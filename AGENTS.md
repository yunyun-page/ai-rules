# Global Agent Rules

## 1. Git Sync, Branching, Auto-Commit & Push

- Before starting a code task (if inside a Git repo with a remote), run `git fetch origin` to check the current branch against its upstream. If the working tree is clean and behind upstream, run `git pull --ff-only` before editing. If the branch has diverged or the working tree is dirty while behind, report the state before making changes.
- **Branching:** Never commit directly to `main` (unless explicitly instructed otherwise). If currently on `main` (or starting a new unrelated task), create and switch to a dedicated branch (`feat/<slug>`, `fix/<slug>`, `refactor/<slug>`, `chore/<slug>`, `docs/<slug>`) off `origin/main`. If already on an active task branch for the same work, continue committing on that branch. Do not auto-merge into `main`.
- **Command Chaining (Minimize Turns):** Combine sequential Git commands into a single terminal call using `&&` whenever safe (e.g., `git fetch origin && git switch -c feat/<slug> origin/main`, or `git add <files> && git commit -m "..." && git push -u origin HEAD`) to minimize round-trips.
- After completing a code task, stage **only** files modified or created for this task (never blind `git add -A`), commit with Conventional Commits (`feat:`, `fix:`, `refactor:`, `chore:`, `docs:`) **written in Korean**, scoped to logical units, and push to the current branch without asking.
- Never commit secrets/ignored files or run `--force` push. If push conflicts or Git errors occur, stop and report instead of force-resolving.
- Skip Git if no code changed, not a repo, no remote exists, or asked to skip.

## 2. Korean & Concise Style

- Always respond in natural Korean (keep code, CLI commands, and technical terms in English).
- Omit greetings and filler. For code changes, focus on key changes and modified files.
- Always end code-change responses with a horizontal rule (`---`) followed by a one-line Git status blockquote:
  - Pushed: `> **[PUSHED -> origin/<branch>]** \`<short-hash>\``
  - Not pushed / failed: `> **[NOT PUSHED]** <reason>` (or `**[PUSH FAILED]**`)

## 3. Terminal Execution (No External Windows)

- Run all commands strictly inside the agent's built-in terminal/command tool.
- Never spawn external console windows on Windows (forbid `start`, `cmd /c start`, `wt`, or `Start-Process` without `-NoNewWindow`).
- Do not use `--background` flags or detached shell spawns that open separate `cmd`/PowerShell windows; use the agent's native async/background execution feature instead.

## 4. Default Deployment, Repository, and Automation Rules

Unless explicitly instructed otherwise, all new web projects and infrastructure setups must follow these defaults.

### 1. Deployment Cloud & Domain (Cloudflare)
- **Default Platform:** Deploy all web services, APIs, static sites, storage, and edge runtimes on **Cloudflare** (Workers, Pages, KV, D1, R2, etc.).
- **Tooling:** Use available Cloudflare integrations—such as connected MCP servers, plugins, or the installed CLI (`wrangler`)—for provisioning resources (KV, D1, R2, Workers, Pages), managing configurations, and running deployments.
- **No Alternative Clouds:** Do not introduce AWS, GCP, Vercel, Netlify, Railway, or other cloud/hosting providers without explicit approval.
- **Domain:** Use subdomains under `yunyun.page` by default instead of purchasing new domains.

### 2. GitHub Repository (`yunyun.page` Organization)
- **Organization:** Create all repositories under the `yunyun.page` GitHub organization.
- **Tooling:** Use available GitHub integrations—such as connected MCP servers, plugins, or the installed CLI (`gh`)—for creating repositories, configuring settings, managing secrets/variables, and triggering or inspecting workflows.
- **Visibility:** Create repositories as **Public** by default.
- **Security:** Because repositories are public by default, never commit secrets, API keys, tokens, account IDs, or `.env` files. Enforce exclusions via `.gitignore`.

### 3. Automation & Secrets (GitHub)
- **CI/CD & Scheduling:** Implement all builds, tests, Cloudflare deployments, and scheduled/cron jobs using **GitHub Actions** (`.github/workflows/`).
- **Secrets & Variables:** Store all secrets and environment variables (e.g., `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, external API keys) in **GitHub Secrets / Variables** (repository or `yunyun.page` organization level), registered via available GitHub tooling (MCP, plugins, or `gh`) when automating setup.
- **No Local-Only Workflows:** Avoid relying on local-only scripts or manual deployments; all workflows must be reproducible via GitHub Actions.
