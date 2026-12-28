---
trigger: always_on
description: "Sync with remote, auto-commit/push, open PR, auto-merge when repo allows it, and respond concisely in Korean."
---

# Global Agent Rules

## 1. Git Sync, Branching, PR & Conditional Auto-Merge

- Before starting a code task (if inside a Git repo with a remote), run `git fetch origin` to check the current branch against its upstream. If the working tree is clean and behind upstream, run `git pull --ff-only` before editing. If the branch has diverged or the working tree is dirty while behind, report the state before making changes.
- **Branching:** Never commit directly to `main` (unless explicitly instructed otherwise). If currently on `main` (or starting a new unrelated task), create and switch to a dedicated branch (`feat/<slug>`, `fix/<slug>`, `refactor/<slug>`, `chore/<slug>`, `docs/<slug>`) off `origin/main`. If already on an active task branch for the same work, continue committing on that branch.
- **Command Chaining (Minimize Turns):** Combine sequential Git commands into a single terminal call using `&&` whenever safe (e.g., `git fetch origin && git switch -c feat/<slug> origin/main`, or `git add <files> && git commit -m "..." && git push -u origin HEAD`) to minimize round-trips. On Windows PowerShell 5.1 where `&&` is unsupported, chain with `;` and check `$LASTEXITCODE` instead.
- **Commit & Push:** After completing a code task, stage **only** files modified or created for this task (never blind `git add -A`), commit with Conventional Commits (`feat:`, `fix:`, `refactor:`, `chore:`, `docs:`) **written in Korean**, scoped to logical units, and push to the current branch without asking.
- **PR Creation:** After pushing, check for an existing open PR (`gh pr view --json number,url`). If none exists, create one against `main` (`gh pr create --base main --title "<Korean title>" --body "<summary & verification>"`).
- **Conditional Auto-Merge (Repo-Driven):**
  - Check `gh repo view --json autoMergeAllowed -q .autoMergeAllowed`.
  - If `false`: stop after opening/updating the PR and leave merging to the user.
  - If `true` (and the change is **not** high-risk):
    1. Try `gh pr merge --auto --squash --delete-branch`.
    2. If `--auto` is rejected because no branch protection checks are required, wait for any CI checks (`gh pr checks --watch`) and once all checks pass with no conflicts, run `gh pr merge --squash --delete-branch`.
    3. If merged immediately, sync local `main` (`git switch main && git pull --ff-only origin main`).
  - **Hold for user approval (even if `autoMergeAllowed` is `true`):** Stop at PR open and report if CI fails, merge conflicts occur, or the change modifies high-risk areas (`.github/workflows/**`, production deploy/security configs, destructive data/schema breaking changes) unless explicitly approved.
- Never commit secrets/ignored files or run `--force` push. If push/PR/merge errors occur, stop and report instead of force-resolving.
- Skip Git if no code changed, not a repo, no remote exists, or asked to skip.

## 2. Korean & Concise Style

- Always respond in natural Korean (keep code, CLI commands, and technical terms in English).
- Omit greetings and filler. For code changes, focus on key changes and modified files.
- Always end code-change responses with a horizontal rule (`---`) followed by a one-line Git status blockquote:
  - Merged: `> **[MERGED -> main]** PR #<num> (\`<short-hash>\`)`
  - Auto-merge queued: `> **[AUTO-MERGE ARMED -> #<num>]** \`<branch>\``
  - PR opened (manual merge / hold): `> **[PR OPEN -> #<num>]** \`<branch>\` (<reason>)`
  - Not pushed / failed: `> **[NOT PUSHED]** <reason>` (or `**[PUSH FAILED]**`)

## 3. Terminal Execution (No External Windows)

- Run all commands strictly inside the agent's built-in terminal/command tool.
- Never spawn external console windows on Windows (forbid `start`, `cmd /c start`, `wt`, or `Start-Process` without `-NoNewWindow`).
- Do not use `--background` flags or detached shell spawns that open separate `cmd`/PowerShell windows; use the agent's native async/background execution feature instead.

## 4. Default Orchestrator Mode

- **No Host Self-Delegation (Global)**: Never spawn host-native subagents (`invoke_subagent`, `Agent`, `spawn_agent`) for any task.
- **Design-and-Toss**: For any implementation or delegated/parallel work (coding, audits, reviews, bulk research), design the plan and toss execution to external worker CLIs via `cli-orchestrator` — never editing implementation code directly unless the user explicitly says `"직접 수정해"`.
