# ai-rules

Global AI coding-agent rule files, linked to each CLI's global instruction path via symbolic links.

## Files

- `AGENTS.md` — global agent rules (Git sync/branching/auto-commit, Korean & concise style, terminal execution)
- `deploy-defaults.md` — default deployment, repository, and automation rules (Cloudflare, GitHub org, GitHub Actions)
- `link.ps1` — creates/updates symbolic links to both files (backs up existing regular files to `.bak`)

## Setup on a new PC

```powershell
git clone https://github.com/yunyun-page/ai-rules.git "$env:USERPROFILE\ai-rules"
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\ai-rules\link.ps1"
```

- `AGENTS.md` is linked to each CLI's primary global instruction file.
- `deploy-defaults.md` is linked separately for CLIs that load additional global instruction files (OpenCode, Kilo, CodeBuddy, Kiro, Antigravity rules dir).
- Run `link.ps1` again after pulling updates; symlinks always point to this repo's files.
- If native symlink creation is blocked by Windows permissions, `link.ps1` automatically falls back to Git for Windows `ln.exe` (`winsymlinks:nativestrict`), so Git for Windows must be installed.
