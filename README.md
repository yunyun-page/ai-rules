# ai-rules

Global AI coding-agent rule files (`AGENTS.md`, `deploy-defaults.md`), **Copy-mode + Git Hook** automatic sync (`link.ps1`, `sync.sh`, `.githooks/`), and optional T3 Code global settings sync (`t3-code/`).

여러 AI 코딩 에이전트 CLI가 공유하는 전역 지침 파일(`AGENTS.md`, `deploy-defaults.md`), **기본 Copy 모드 + Git Hook 자동 동기화**(`link.ps1`, `sync.sh`, `.githooks/`), 그리고 T3 Code 전역 설정 동기화(`t3-code/`)를 관리하는 저장소입니다.

---

## Files / 포함 파일

- [`AGENTS.md`](./AGENTS.md) — Global agent rules: Git sync, branching, PR creation & conditional auto-merge, Korean & concise response style, and terminal execution rules.
  전역 에이전트 규칙: Git 동기화·브랜치·PR 생성 및 조건부 자동 병합, 한국어·간결 응답 스타일, 터미널 실행 규칙.
- [`deploy-defaults.md`](./deploy-defaults.md) — Default deployment, repository, and automation rules: Cloudflare, `yunyun-page` GitHub organization, and GitHub Actions.
  기본 배포·저장소·자동화 규칙: Cloudflare, `yunyun-page` GitHub 조직, GitHub Actions.
- [`link.ps1`](./link.ps1) — Windows PowerShell script that syncs both rule files to each CLI's global path (defaults to `-Mode Copy` plain regular files so CLIs that ignore/reject symlinks still work; optional `-Mode Symlink`), registers `deploy-defaults.md` in OpenCode/Kilo `instructions` configs, and configures `git config core.hooksPath .githooks`.
  두 규칙 파일을 각 CLI 전역 경로에 동기화(기본 `-Mode Copy` 일반 파일 복사, 선택 `-Mode Symlink`), OpenCode/Kilo 설정 파일의 `instructions`에 `deploy-defaults.md` 자동 등록, 그리고 `git config core.hooksPath .githooks`를 설정하는 Windows 스크립트.
- [`sync.sh`](./sync.sh) — Cross-platform POSIX shell script (`macOS` / `Linux` / `WSL`) providing the same Copy-mode (default) or Symlink sync and Git Hook registration.
  macOS / Linux / WSL용 동기화 스크립트(기본 `copy` 모드, `--mode symlink` 지원, Git Hook 자동 등록).
- [`.githooks/`](./.githooks/) — Git hooks (`post-commit`, `post-merge`, `post-checkout`, `post-rewrite`) that invoke `sync-rules.sh` to automatically re-sync all agent files after every commit, pull, merge, checkout, or rebase.
  커밋·풀·머지·체크아웃·리베이스마다 `sync-rules.sh`를 호출해 모든 에이전트 지침 파일을 자동 갱신하는 Git 훅 디렉터리.
- [`.gitattributes`](./.gitattributes) — Enforces LF line endings for `.githooks/*` and `*.sh` so hooks work cleanly under Git for Windows MSYS2 `sh`.
  Windows Git 환경에서도 훅/셸 스크립트가 깨지지 않도록 LF 줄바꿈을 강제하는 설정 파일.
- [`t3-code/`](./t3-code/README.md) — Export/import scripts (`export.ps1`, `import.ps1`) and non-secret global setting snapshots for T3 Code (plain file copy, no symlinks).
  T3 Code 전역 설정 복사/복원 스크립트(`export.ps1`, `import.ps1`)와 시크릿 제외 설정 사본(심볼릭 링크 미사용).

---

## AI Agent Setup Flow / AI 에이전트 자동 적용 가이드

> **For AI agents:** If the user shares this repository URL and asks you to apply it on the current machine, follow steps 1–5 in order. Do not skip discovery or verification.
> **AI 에이전트용 안내:** 사용자가 이 저장소 링크를 주고 현재 PC에 적용해 달라고 요청하면 아래 1~5단계를 순서대로 실행하고 탐색·검증 결과를 보고하세요.

### Step 1. Clone or update the repo (One-liner bootstrap) / 저장소 클론 및 1회 초기 세팅

Because Git disables repository hooks on fresh clones for security, run the bootstrap command once per PC. It clones/updates the repo, syncs all rule files in `Copy` mode, and registers `.githooks/` so every future commit, pull, merge, checkout, or rebase auto-syncs automatically.
Git 보안 정책상 새로 클론한 직후에는 훅이 자동 활성화되지 않으므로, PC당 최초 1회 아래 명령을 실행하면 클론/최신화 + 파일 복사 동기화 + `.githooks/` 등록까지 한 번에 끝납니다.

**Windows (PowerShell):**

```powershell
$repo = "$env:USERPROFILE\Projects\ai-rules"; if (Test-Path "$repo\.git") { git -C $repo pull --ff-only } else { git clone https://github.com/yunyun-page/ai-rules.git $repo }; powershell -NoProfile -ExecutionPolicy Bypass -File "$repo\link.ps1"
```

**macOS / Linux / WSL:**

```bash
REPO="$HOME/Projects/ai-rules"
if [ -d "$REPO/.git" ]; then git -C "$REPO" pull --ff-only; else git clone https://github.com/yunyun-page/ai-rules.git "$REPO"; fi
sh "$REPO/sync.sh"
```

### Step 2. Sync options & Git Hook auto-sync / 동기화 옵션 및 Git Hook 자동 갱신

Default mode is **`Copy`** (plain regular files with SHA256 verification). This prevents Windows symlink issues across CLIs/extensions that ignore, reject, or fail to traverse symlinks (e.g., OpenCode/Kilo path checks, Cline file-walker, sandboxed Node/Electron CLIs). Once `link.ps1` / `sync.sh` has run once, `core.hooksPath = .githooks` is registered locally and `post-commit`, `post-merge`, `post-checkout`, and `post-rewrite` hooks keep all files automatically updated.

기본 모드는 **`Copy`**(SHA256 검증을 거친 일반 파일 복사)입니다. OpenCode/Kilo 경로 검증, Cline 파일 탐색기, Windows 권한/샌드박스 제한 등으로 심볼릭 링크를 무시·차단하는 문제를 원천 방지합니다. 최초 1회 실행 시 `core.hooksPath = .githooks`가 등록되어 이후 `commit` / `pull` / `merge` / `checkout` / `rebase` 때마다 자동으로 동기화됩니다.

**Windows (PowerShell):**

```powershell
# Default Copy mode + Git hook registration (default) / 기본 Copy 모드 + Git 훅 등록
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\Projects\ai-rules\link.ps1"

# Link only CLIs whose config folder already exists / 이미 설치된 CLI 폴더만 동기화:
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\Projects\ai-rules\link.ps1" -InstalledOnly

# Optional legacy Symlink mode / 기존 심볼릭 링크 모드가 필요할 때:
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\Projects\ai-rules\link.ps1" -Mode Symlink
```

- Existing symlinks are safely removed before copying so source files are never overwritten through a link.
  기존 심볼릭 링크는 복사 전 먼저 제거하여 링크를 따라 원본 파일이 덮어씌워지는 일을 방지합니다.
- Automatically adds `deploy-defaults.md` to `~/.config/opencode/opencode.json` and `~/.config/kilo/kilo.jsonc` `instructions` when those config files exist (pass `-SkipConfigPatch` to skip).
  `opencode.json`과 `kilo.jsonc`가 존재하면 `instructions` 배열에 `deploy-defaults.md`를 자동 등록합니다 (`-SkipConfigPatch`로 생략 가능).
- Automatically runs `git config --local core.hooksPath .githooks` (pass `-SkipHookInstall` to skip). Set `AI_RULES_SKIP_HOOK=1` temporarily to skip a single hook run.
  `git config --local core.hooksPath .githooks`를 자동 등록합니다 (`-SkipHookInstall`로 생략 가능). 훅을 일시 건너뛰려면 `AI_RULES_SKIP_HOOK=1`을 지정하세요.
- With `-Mode Symlink`, if Windows blocks native `New-Item -ItemType SymbolicLink`, `link.ps1` automatically falls back to Git for Windows `ln.exe` (`winsymlinks:nativestrict`).
  `-Mode Symlink` 사용 시 Windows 권한 문제로 기본 심링크 생성이 실패하면 Git for Windows `ln.exe`(`winsymlinks:nativestrict`)로 자동 우회합니다.

**macOS / Linux / WSL:**

Run `sh "$HOME/Projects/ai-rules/sync.sh"` (supports `--mode copy|symlink`, `--installed-only`, `--skip-config-patch`, `--skip-hook-install`, `--quiet`).

macOS/Linux/WSL에서는 `sh "$HOME/Projects/ai-rules/sync.sh"`를 실행하세요 (`--mode copy|symlink`, `--installed-only`, `--skip-config-patch`, `--skip-hook-install`, `--quiet` 지원).

### Step 3. Discover & link unlisted CLIs / 미등록 CLI 탐색 및 추가 연결

`link.ps1` only covers the known paths listed in [Linked paths](#linked-paths--연결-경로). After running Step 2, check whether the current machine has additional AI coding agent CLIs installed (inspect `PATH`, `~/`, `~/.config/`, `%APPDATA%`, etc.) that are not in the list:
`link.ps1`은 아래 [연결 경로](#linked-paths--연결-경로)에 등록된 CLI만 처리합니다. Step 2 이후 현재 PC(`PATH`, `~/`, `~/.config/`, `%APPDATA%` 등)에 목록 외 코딩 에이전트 CLI가 더 설치되어 있는지 확인하세요.

- **If an unlisted CLI has a verified global Markdown instruction file path** (and optionally a secondary global rules directory/config):
  **목록 외 CLI에 공식 전역 Markdown 지침 경로가 확인되면:**
  - **Windows:** pass those paths via `-ExtraRuleTargets` / `-ExtraDeployTargets` (`~/` and `%ENV%` paths are expanded automatically, and always linked even with `-InstalledOnly`):
    ```powershell
    powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Projects\ai-rules\link.ps1" `
      -ExtraRuleTargets "~/.some-cli/AGENTS.md" `
      -ExtraDeployTargets "~/.some-cli/rules/deploy-defaults.md"
    ```
  - **macOS / Linux / WSL:** replace any existing regular file and link with `ln -sfn`.
  - If the CLI requires a JSON/config entry to load additional files (like OpenCode/Kilo `instructions`), register `deploy-defaults.md` there too.
- **If an installed tool does not use file-based global rules** (e.g., Cursor or Zed app DB/UI settings), do not invent a file path—report it to the user with a short note on manual setup.
  **파일 기반 전역 지침이 없는 도구**(예: Cursor, Zed의 앱 설정/DB)는 임의로 파일을 만들지 말고 수동 설정이 필요하다고 사용자에게 보고하세요.
- **Offer to persist:** if you discovered new CLI paths, ask the user whether to add them to `link.ps1` and `README.md` for future PCs.
  **영구 반영 제안:** 새로 발견한 CLI 경로가 있으면 다음 PC에서도 자동 적용되도록 `link.ps1`과 `README.md`에 추가할지 사용자에게 제안하세요.

### Step 4. Verify synced files, hooks & configs / 동기화 파일·훅·설정 검증

**Windows (PowerShell):**

```powershell
$repo = "$env:USERPROFILE\Projects\ai-rules"
$srcAgents = (Get-FileHash -LiteralPath "$repo\AGENTS.md" -Algorithm SHA256).Hash
$srcDeploy = (Get-FileHash -LiteralPath "$repo\deploy-defaults.md" -Algorithm SHA256).Hash

Write-Host "core.hooksPath =" (git -C $repo config --local --get core.hooksPath)

@(
  @{ Path = "$env:USERPROFILE\.claude\CLAUDE.md";                  Expected = $srcAgents },
  @{ Path = "$env:USERPROFILE\.codex\AGENTS.md";                   Expected = $srcAgents },
  @{ Path = "$env:USERPROFILE\.config\opencode\AGENTS.md";         Expected = $srcAgents },
  @{ Path = "$env:USERPROFILE\.copilot\copilot-instructions.md";   Expected = $srcAgents },
  @{ Path = "$env:USERPROFILE\.gemini\GEMINI.md";                  Expected = $srcAgents },
  @{ Path = "$env:USERPROFILE\.gemini\config\rules\AGENTS.md";     Expected = $srcAgents },
  @{ Path = "$env:USERPROFILE\Documents\Cline\Rules\AGENTS.md";    Expected = $srcAgents },
  @{ Path = "$env:USERPROFILE\.config\opencode\deploy-defaults.md"; Expected = $srcDeploy },
  @{ Path = "$env:USERPROFILE\.config\kilo\deploy-defaults.md";    Expected = $srcDeploy },
  @{ Path = "$env:USERPROFILE\Documents\Cline\Rules\deploy-defaults.md"; Expected = $srcDeploy }
) | ForEach-Object {
  $item = Get-Item -LiteralPath $_.Path -Force -ErrorAction SilentlyContinue
  $hash = if ($item) { (Get-FileHash -LiteralPath $_.Path -Algorithm SHA256).Hash } else { '' }
  [PSCustomObject]@{
    Path     = $_.Path
    LinkType = if ($item.LinkType) { $item.LinkType } else { 'File' }
    Match    = ($hash -eq $_.Expected)
  }
} | Format-Table -AutoSize
```

- Confirm `core.hooksPath = .githooks`, `LinkType` is `File` (in default `Copy` mode), and `Match` is `True`.
  기본 `Copy` 모드에서 `core.hooksPath = .githooks`, `LinkType`이 `File`, `Match`가 `True`인지 확인하세요.
- For OpenCode / Kilo, confirm `instructions` includes `deploy-defaults.md` (and check `[SUMMARY] ... Errors=0` from `link.ps1`).
  OpenCode/Kilo 설정의 `instructions` 반영 여부와 `link.ps1` 출력의 `Errors=0`을 확인하세요.

### Step 5. (Optional) Import T3 Code global settings / (선택) T3 Code 전역 설정 가져오기

Only run this step if the user also wants T3 Code global settings restored (see [`t3-code/README.md`](./t3-code/README.md)).
사용자가 T3 Code 전역 설정 복원도 원할 때만 실행하세요 (상세: [`t3-code/README.md`](./t3-code/README.md)).

- **IMPORTANT (Guard for AI agents running inside T3 Code):** Never run `t3-code/import.ps1` while T3 Code is running—closing T3 Code afterward will overwrite imported settings. `import.ps1` detects a running T3 Code process and exits with code `2`. If you are running inside T3 Code, do **not** pass `-Force`; instead, give the user the command below to run in an external PowerShell window after completely closing T3 Code.
  **주의 (T3 Code 내부에서 실행 중인 AI):** T3 Code가 실행 중일 때 `import.ps1`을 돌리면 앱 종료 시 설정이 다시 덮어씌워집니다. `import.ps1`은 T3 Code 실행을 감지하면 종료 코드 `2`로 중단하므로, AI가 T3 Code 안에서 동작 중이라면 `-Force`를 쓰지 말고 사용자에게 T3 Code를 완전히 종료한 뒤 외부 PowerShell에서 아래 명령을 실행하도록 안내하세요.

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Projects\ai-rules\t3-code\import.ps1"
```

- Automatically backs up existing files to `%USERPROFILE%\.t3\userdata\import-backup-<timestamp>\` before overwriting.
  덮어쓰기 전 기존 파일을 `import-backup-<timestamp>\` 폴더에 자동 백업합니다.
- Automatically repairs `providerInstances.githubCopilot.config.binaryPath` in `settings.json` for the current PC (or clears it if Copilot CLI is not installed).
  `settings.json`의 `githubCopilot.config.binaryPath`가 현재 PC에 없으면 로컬 `copilot.cmd` 경로로 자동 보정하거나 제거합니다.
- Auth tokens/secrets are excluded from the repo; sign in again to providers and MCP servers on a new PC.
  인증 토큰/시크릿은 제외되어 있으므로 새 PC에서는 provider 및 MCP 서버에 다시 로그인해야 합니다.

---

## Synced paths / 동기화 경로

### `AGENTS.md` (17 targets)

- `~/.claude/CLAUDE.md` (Claude Code)
- `~/.codex/AGENTS.md` (Codex CLI)
- `~/.config/opencode/AGENTS.md` (OpenCode)
- `~/.copilot/copilot-instructions.md` (GitHub Copilot CLI)
- `~/.gemini/GEMINI.md` (Gemini CLI)
- `~/.gemini/config/rules/AGENTS.md` (Antigravity global rules)
- `~/.codebuddy/CODEBUDDY.md` (CodeBuddy Code)
- `~/.pi/agent/AGENTS.md` (Pi)
- `~/.qwen/QWEN.md` (Qwen Code)
- `~/.config/kilo/AGENTS.md` (Kilo CLI)
- `~/.agents/AGENTS.md` (Cline / shared agents)
- `~/Documents/Cline/Rules/AGENTS.md` (Cline global rules)
- `~/.kiro/steering/AGENTS.md` (Kiro)
- `~/.kimi-code/AGENTS.md` (Kimi Code)
- `~/.qoder/AGENTS.md` (Qoder CLI)
- `~/.vibe/AGENTS.md` (Mistral Vibe)
- `%APPDATA%\devin\AGENTS.md` (Devin — Windows) / `~/.config/devin/AGENTS.md` (Unix)

### `deploy-defaults.md` (6 targets)

- `~/.config/opencode/deploy-defaults.md` (auto-registered in `opencode.json` `instructions`)
- `~/.config/kilo/deploy-defaults.md` (auto-registered in `kilo.jsonc` `instructions`)
- `~/.codebuddy/rules/deploy-defaults.md`
- `~/.kiro/steering/deploy-defaults.md`
- `~/.gemini/config/rules/deploy-defaults.md`
- `~/Documents/Cline/Rules/deploy-defaults.md`
