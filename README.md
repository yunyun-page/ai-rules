# ai-rules

Single source of truth for global AI coding-agent rules (`AGENTS.md`), linked to each CLI's global instruction path via symbolic links.

## Files

- `AGENTS.md` — unified global agent rules (Git sync/branching/auto-commit, Korean & concise style, terminal execution, default deployment/repository/automation rules)
- `link.ps1` — creates/updates symbolic links from each CLI's global instruction path to `AGENTS.md` (backs up existing regular files to `.bak`)

## Setup on a new PC

```powershell
git clone https://github.com/yunyun-page/ai-rules.git "$env:USERPROFILE\ai-rules"
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\ai-rules\link.ps1"
```

- Run `link.ps1` again after pulling updates; symlinks always point to this repo's `AGENTS.md`.
- If native symlink creation is blocked by Windows permissions, `link.ps1` automatically falls back to Git for Windows `ln.exe` (`winsymlinks:nativestrict`), so Git for Windows must be installed.
