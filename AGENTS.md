---
trigger: always_on
description: "Sync with remote, auto-commit/push code changes, and respond concisely in Korean."
---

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
