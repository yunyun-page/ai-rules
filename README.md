# ai-rules

Global AI coding-agent rule files, linked to each CLI's global instruction path via symbolic links.

여러 AI 코딩 에이전트 CLI가 공유하는 전역 지침 파일과, 이를 각 CLI의 전역 지침 경로에 심볼릭 링크로 연결하는 스크립트 저장소.

## Files / 포함 파일

- `AGENTS.md` — global agent rules (Git sync/branching/auto-commit, Korean & concise style, terminal execution)
  전역 에이전트 규칙 (Git 동기화·브랜치·자동 커밋/푸시, 한국어·간결 응답 스타일, 터미널 실행 규칙)
- `deploy-defaults.md` — default deployment, repository, and automation rules (Cloudflare, GitHub org, GitHub Actions)
  기본 배포·저장소·자동화 규칙 (Cloudflare, GitHub 조직, GitHub Actions)
- `link.ps1` — creates/updates symbolic links to both files (backs up existing regular files to `.bak`)
  두 파일을 각 CLI 전역 지침 경로에 심볼릭 링크로 연결 (기존 일반 파일은 `.bak`으로 백업 후 교체)

## Setup on a new PC / 새 PC에서 설정

```powershell
git clone https://github.com/yunyun-page/ai-rules.git "$env:USERPROFILE\ai-rules"
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\ai-rules\link.ps1"
```

- `AGENTS.md` is linked to each CLI's primary global instruction file.
  `AGENTS.md`는 각 CLI의 기본 전역 지침 파일 경로에 연결됨.
- `deploy-defaults.md` is linked separately for CLIs that load additional global instruction files (OpenCode, Kilo, CodeBuddy, Kiro, Antigravity rules dir).
  `deploy-defaults.md`는 전역 지침 파일을 여러 개 로드할 수 있는 CLI(OpenCode, Kilo, CodeBuddy, Kiro, Antigravity rules dir)에 별도로 연결됨.
- Run `link.ps1` again after pulling updates; symlinks always point to this repo's files.
  업데이트 후 `git pull` 하고 `link.ps1`을 다시 실행하면 링크가 최신 상태로 유지됨.
- If native symlink creation is blocked by Windows permissions, `link.ps1` automatically falls back to Git for Windows `ln.exe` (`winsymlinks:nativestrict`), so Git for Windows must be installed.
  Windows 권한 문제로 기본 심볼릭 링크 생성이 실패하면 Git for Windows의 `ln.exe`(`winsymlinks:nativestrict`)로 자동 우회하므로 Git for Windows가 설치되어 있어야 함.

## Linked paths / 연결 경로

### `AGENTS.md`

- `~/.claude/CLAUDE.md`
- `~/.codex/AGENTS.md`
- `~/.config/opencode/AGENTS.md`
- `~/.copilot/copilot-instructions.md`
- `~/.gemini/GEMINI.md`
- `~/.gemini/config/rules/AGENTS.md`
- `~/.codebuddy/CODEBUDDY.md`
- `~/.pi/agent/AGENTS.md`
- `~/.qwen/QWEN.md`
- `~/.config/kilo/AGENTS.md`
- `~/.agents/AGENTS.md`
- `~/.kiro/steering/AGENTS.md`
- `~/.kimi-code/AGENTS.md`
- `~/.qoder/AGENTS.md`
- `~/.vibe/AGENTS.md`
- `%APPDATA%\devin\AGENTS.md`

### `deploy-defaults.md`

- `~/.config/opencode/deploy-defaults.md` (`opencode.json` `instructions`)
- `~/.config/kilo/deploy-defaults.md` (`kilo.jsonc` `instructions`)
- `~/.codebuddy/rules/deploy-defaults.md`
- `~/.kiro/steering/deploy-defaults.md`
- `~/.gemini/config/rules/deploy-defaults.md`
