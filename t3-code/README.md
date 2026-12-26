# T3 Code 전역 설정 export / import

T3 Code의 전역 설정 파일을 `t3-code\userdata\`로 단순 복사(export)하고, 다른 PC에서 그대로 덮어쓰기(import)하기 위한 폴더입니다. 심볼릭 링크(SymbolicLink)는 사용하지 않습니다.

## 실제 T3 Code 저장 경로

| 용도 | 경로 | 비고 |
|---|---|---|
| 서버 userdata (설정 본체) | `%USERPROFILE%\.t3\userdata` | `export.ps1` / `import.ps1` 기본 대상 |
| Electron 프로필 | `%APPDATA%\t3code-v2` | 캐시·브라우저 저장소·암호화 키 포함 → export 제외 |
| 업데이터/설치 | `%LOCALAPPDATA%\t3code-updater`, `%LOCALAPPDATA%\Programs\t3code` | 앱 바이너리 → export 제외 |
| `.t3` 기타 | `%USERPROFILE%\.t3\{bin,caches,scratch,tools,worktrees}`, `usage-host-id` | 로컬 전용 → export 제외 |

`%APPDATA%\t3-code`, `%USERPROFILE%\.config\t3-code` 경로는 이 PC에 존재하지 않습니다.

## 동기화 대상 (`t3-code\userdata\`로 복사)

| 파일 | 내용 |
|---|---|
| `settings.json` | 전역 설정 (provider 인스턴스, MCP 서버, 모델 선택/숨김, telemetry, idle compaction 등) |
| `client-settings.json` | UI/테마·글꼴·알림·브라우저·음성/받아쓰기 등 클라이언트 설정 |
| `keybindings.json` | 단축키 |
| `keybindings-migrations` | 단축키 마이그레이션 적용 기록 |
| `themes/` | 사용자 테마 (현재 비어 있음, 파일이 있으면 재귀 복사) |

## 제외 대상 (`.gitignore`에도 등록됨)

- 인증/비밀: `userdata/secrets/`, `userdata/clerk/`(Clerk 토큰), `userdata/providers/`(provider OAuth 토큰 포함), `*.bin`, `*token*.json`, `*secret*`
- 로그/캐시: `userdata/logs/`, `userdata/model-manifest.json`, `.t3\caches`, `.t3\scratch`, `%APPDATA%\t3code-v2`
- 로컬 상태/프로젝트 목록: `userdata/statev2.sqlite*`(프로젝트·스레드·로컬 경로 포함), `userdata/server-owner.sqlite*`, `userdata/attachments/`, `userdata/server-browser/`
- 로컬 환경/런타임: `userdata/shell-environment-cache.json`(PATH 등), `userdata/server-runtime.json`, `userdata/telemetry-health.json`, `userdata/acp/`, `userdata/cli-command-*`, `userdata/desktop-host-scope`, `userdata/environment-id`, `userdata/anonymous-id`, `userdata/compacted-at-v2`
- 화면/창 상태: `userdata/desktop-settings.json`(`mainWindowBounds` — 현재 모니터 기준 창 위치·크기)
- 도구/바이너리: `.t3\tools`, `.t3\bin`, `.t3\worktrees`, `%LOCALAPPDATA%\t3code-updater`

## 사용법

현재 PC 설정을 저장소로 내보내기 (T3 Code 실행 중에도 가능):

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\ai-rules\t3-code\export.ps1"
```

다른 PC에서 저장소 설정으로 덮어쓰기 (**T3 Code를 완전히 종료한 뒤** 실행):

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\ai-rules\t3-code\import.ps1"
```

- `export.ps1 -Source <userdata 경로>`, `import.ps1 -Target <userdata 경로>`로 경로를 바꿀 수 있습니다.
- 기존 파일은 백업 없이 덮어씁니다(`Copy-Item -Force`).

## 다른 PC에서 주의할 점

동기화 대상 파일에는 이 PC 전용 값이 일부 들어 있으므로, 다른 PC에서 import한 뒤 필요하면 다시 지정하세요.

- `settings.json` → `providerInstances.githubCopilot.config.binaryPath`: 현재 PC의 Copilot CLI 절대 경로 (`C:\Users\qqeew\AppData\Roaming\npm\copilot.cmd`)
- `settings.json` → `projectSettingsOverrides`: 이 PC의 프로젝트 ID 기준 항목
- `client-settings.json` → `voiceMicrophones`: 이 PC의 마이크 장치 ID 목록

인증 정보(provider 로그인, Clerk 토큰, MCP 비밀)는 export에 포함되지 않으므로 다른 PC에서 각각 다시 로그인해야 합니다.
