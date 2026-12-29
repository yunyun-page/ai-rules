---
trigger: always_on
description: "Sync with remote, auto-commit/push, open PR, auto-merge when repo allows it, and respond concisely in Korean."
---

# Global Agent Rules

## 1. Git Sync, Branching, PR & Conditional Auto-Merge

- Before starting a code task (if inside a Git repo with a remote), run `git fetch origin` and check the current branch against its upstream. Resolve the repository's default branch (`<default>`) dynamically via `gh api repos/:owner/:repo -q .default_branch` (or `git symbolic-ref --short refs/remotes/origin/HEAD` stripped of `origin/`) — never hardcode `main`. If the working tree is clean and behind upstream, run `git pull --ff-only` before editing. If the branch has diverged or the working tree is dirty while behind, report the state before making changes.
- **Branching:** Never commit directly to `<default>` (unless explicitly instructed otherwise). If currently on `<default>` (or starting a new unrelated task), create and switch to a dedicated branch (`feat/<slug>`, `fix/<slug>`, `refactor/<slug>`, `chore/<slug>`, `docs/<slug>`) off `origin/<default>`. If already on an active task branch for the same work, continue committing on that branch.
- **Command Chaining (Minimize Turns):** Combine sequential Git commands into a single terminal call to minimize round-trips. On Windows PowerShell 5.1 (where `&&` is unsupported), chain with `;` and check `$LASTEXITCODE` (e.g., `git fetch origin; if ($LASTEXITCODE -eq 0) { git switch -c feat/<slug> origin/<default> }`). On POSIX shells, use `&&`.
- **Commit & Push:** After completing a code task, stage **only** files modified or created for this task (never blind `git add -A`), commit with Conventional Commits (`feat:`, `fix:`, `refactor:`, `chore:`, `docs:`) **written in Korean**, scoped to logical units, and push to the current branch without asking.
- **PR Creation:** After pushing, check for an existing open PR using `gh pr view --json number,url,state` (only treat `state == "OPEN"` as an existing open PR). If none exists, create one against `<default>` (`gh pr create --base <default> --title "<Korean title>" --body "<summary & verification>"`).
- **Conditional Auto-Merge (Repo-Driven):**
  - Fetch repo settings in one call (do **not** use `gh repo view --json autoMergeAllowed`, which does not exist in `gh`):
    `gh api repos/:owner/:repo --jq '{default_branch, allow_auto_merge, allow_squash_merge, allow_merge_commit, allow_rebase_merge}'`
  - Choose merge flag `<strategy>` from the allowed methods: `--squash` if `allow_squash_merge` is `true`, else `--merge` if `allow_merge_commit` is `true`, else `--rebase`.
  - If `allow_auto_merge` is `false`: stop after opening/updating the PR and leave merging to the user.
  - If `allow_auto_merge` is `true` (and the change is **not** high-risk):
    1. Try `gh pr merge --auto <strategy> --delete-branch`.
    2. If `--auto` is rejected because no branch protection checks are required, check whether CI checks exist (`gh pr checks`).
       - If checks exist: wait with `gh pr checks --watch`; once all checks pass with no conflicts, run `gh pr merge <strategy> --delete-branch`. If any check fails, stop and report.
       - If no checks exist at all (do not treat `no checks reported` as a CI failure): run `gh pr merge <strategy> --delete-branch`.
    3. If merged immediately, sync local `<default>` (`git switch <default>; if ($LASTEXITCODE -eq 0) { git pull --ff-only origin <default> }`, or `&&` on POSIX).
  - **Hold for user approval (even if `allow_auto_merge` is `true`):** Stop at PR open and report if CI fails, merge conflicts occur, or the change modifies high-risk areas (`.github/workflows/**`, production deploy/security configs, destructive data/schema breaking changes) unless explicitly approved.
- Never commit secrets/ignored files or run `--force` push. If push/PR/merge errors occur, stop and report instead of force-resolving.
- Skip Git if no code changed, not a repo, no remote exists, or asked to skip.

## 2. Korean & Concise Style

- Always respond in natural Korean (keep code, CLI commands, and technical terms in English).
- Omit greetings and filler. For code changes, focus on key changes and modified files.
- Always end code-change responses with a horizontal rule (`---`) followed by a one-line Git status blockquote:
  - Merged: `> **[MERGED -> <default>]** PR #<num> (\`<short-hash>\`)`
  - Auto-merge queued: `> **[AUTO-MERGE ARMED -> #<num>]** \`<branch>\``
  - PR opened (manual merge / hold): `> **[PR OPEN -> #<num>]** \`<branch>\` (<reason>)`
  - Not pushed / failed: `> **[NOT PUSHED]** <reason>` (or `**[PUSH FAILED]**`)

## 3. Terminal Execution (No External Windows)

- Run all commands strictly inside the agent's built-in terminal/command tool.
- Never spawn external console windows on Windows (forbid `start`, `cmd /c start`, `wt`, or `Start-Process` without `-NoNewWindow`).
- Do not use `--background` flags or detached shell spawns that open separate `cmd`/PowerShell windows; use the agent's native async/background execution feature instead.
