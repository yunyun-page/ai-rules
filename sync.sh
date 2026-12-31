#!/usr/bin/env sh
# Syncs global AI agent instruction paths to this repo's AGENTS.md and deploy-defaults.md (macOS / Linux / WSL).
# Default mode is "copy" so tools that ignore or reject symlinks still load regular files.
set -eu

MODE="copy"
INSTALLED_ONLY=0
SKIP_CONFIG_PATCH=0
SKIP_HOOK_INSTALL=0
QUIET=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --mode)
      [ "$#" -ge 2 ] || { echo "[ERROR] --mode requires 'copy' or 'symlink'" >&2; exit 1; }
      MODE="$2"
      shift 2
      ;;
    --mode=*)
      MODE="${1#--mode=}"
      shift
      ;;
    --installed-only)
      INSTALLED_ONLY=1
      shift
      ;;
    --skip-config-patch)
      SKIP_CONFIG_PATCH=1
      shift
      ;;
    --skip-hook-install)
      SKIP_HOOK_INSTALL=1
      shift
      ;;
    --quiet)
      QUIET=1
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--mode copy|symlink] [--installed-only] [--skip-config-patch] [--skip-hook-install] [--quiet]"
      exit 0
      ;;
    *)
      echo "[ERROR] Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

case "$MODE" in
  copy|symlink) ;;
  *) echo "[ERROR] Invalid mode '$MODE'. Use 'copy' or 'symlink'." >&2; exit 1 ;;
esac

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SOURCE_AGENTS="$SCRIPT_DIR/AGENTS.md"
SOURCE_DEPLOY="$SCRIPT_DIR/deploy-defaults.md"

for src in "$SOURCE_AGENTS" "$SOURCE_DEPLOY"; do
  if [ ! -f "$src" ]; then
    echo "[ERROR] Source file not found: $src" >&2
    exit 1
  fi
done

UPDATED=0
UNCHANGED=0
SKIPPED=0
ERRORS=0
SYNCED_OPENCODE_DEPLOY=0
SYNCED_KILO_DEPLOY=0

sync_one() {
  src="$1"
  target="$2"
  root="$3"
  tag="${4:-}"

  if [ "$INSTALLED_ONLY" -eq 1 ] && [ -n "$root" ] && [ ! -d "$root" ]; then
    [ "$QUIET" -eq 0 ] && echo "[SKIP] Not installed (missing $root): $target"
    SKIPPED=$((SKIPPED + 1))
    return 0
  fi

  parent="$(dirname -- "$target")"
  if ! mkdir -p "$parent" 2>/dev/null; then
    echo "[ERROR] Failed to create directory: $parent" >&2
    ERRORS=$((ERRORS + 1))
    return 0
  fi

  if [ "$MODE" = "copy" ]; then
    if [ -d "$target" ] && [ ! -L "$target" ]; then
      echo "[ERROR] Target is a directory; refusing to replace: $target" >&2
      ERRORS=$((ERRORS + 1))
      return 0
    fi
    if [ -L "$target" ]; then
      rm -f "$target"
    elif [ -f "$target" ] && cmp -s "$src" "$target"; then
      [ "$QUIET" -eq 0 ] && echo "[OK] Up to date: $target"
      UNCHANGED=$((UNCHANGED + 1))
      mark_tag "$tag"
      return 0
    fi
    if cp "$src" "$target" && [ ! -L "$target" ] && cmp -s "$src" "$target"; then
      [ "$QUIET" -eq 0 ] && echo "[COPIED] $target <- $src"
      UPDATED=$((UPDATED + 1))
      mark_tag "$tag"
    else
      echo "[ERROR] Copy verification failed: $target" >&2
      ERRORS=$((ERRORS + 1))
    fi
  else
    if [ -d "$target" ] && [ ! -L "$target" ]; then
      echo "[ERROR] Target is a directory; refusing to replace: $target" >&2
      ERRORS=$((ERRORS + 1))
      return 0
    fi
    rm -f "$target"
    if ln -sfn "$src" "$target" && [ -L "$target" ]; then
      [ "$QUIET" -eq 0 ] && echo "[LINKED] $target -> $src"
      UPDATED=$((UPDATED + 1))
      mark_tag "$tag"
    else
      echo "[ERROR] Symlink creation failed: $target" >&2
      ERRORS=$((ERRORS + 1))
    fi
  fi
}

mark_tag() {
  case "${1:-}" in
    opencode_deploy) SYNCED_OPENCODE_DEPLOY=1 ;;
    kilo_deploy) SYNCED_KILO_DEPLOY=1 ;;
  esac
}

ensure_json_instruction() {
  cfg="$1"
  entry="$2"

  if [ ! -f "$cfg" ]; then
    [ "$QUIET" -eq 0 ] && echo "[SKIP] Config not found (skipping instructions patch): $cfg"
    return 0
  fi

  if grep -Fq "\"$entry\"" "$cfg"; then
    [ "$QUIET" -eq 0 ] && echo "[OK] instructions already configured: $cfg"
    return 0
  fi

  if ! command -v python3 >/dev/null 2>&1; then
    echo "[WARN] python3 not found; add \"$entry\" to \"instructions\" in $cfg manually." >&2
    return 0
  fi

  if python3 - "$cfg" "$entry" <<'PY'
import re, sys, json
path, entry = sys.argv[1], sys.argv[2]
with open(path, 'r', encoding='utf-8') as f:
    raw = f.read()
nl = '\r\n' if '\r\n' in raw else '\n'
patched = None
if re.search(r'"instructions"\s*:\s*\[\s*\]', raw):
    patched = re.sub(r'("instructions"\s*:\s*)\[\s*\]', r'\1[' + nl + f'    "{entry}"' + nl + '  ]', raw, count=1)
elif re.search(r'"instructions"\s*:\s*\[', raw):
    patched = re.sub(r'("instructions"\s*:\s*\[)', r'\1' + nl + f'    "{entry}",', raw, count=1)
elif re.match(r'^\s*\{\s*\}\s*$', raw):
    patched = '{' + nl + '  "instructions": [' + nl + f'    "{entry}"' + nl + '  ]' + nl + '}'
elif '{' in raw:
    patched = re.sub(r'\{', '{' + nl + '  "instructions": [' + nl + f'    "{entry}"' + nl + '  ],', raw, count=1)
if not patched:
    sys.exit(2)
stripped = re.sub(r'("(?:\\.|[^"\\])*")|//[^\r\n]*|/\*[\s\S]*?\*/', lambda m: m.group(1) or '', patched)
stripped = re.sub(r',(\s*[\}\]])', r'\1', stripped)
json.loads(stripped)
with open(path + '.bak', 'w', encoding='utf-8') as f:
    f.write(raw)
with open(path, 'w', encoding='utf-8') as f:
    f.write(patched)
PY
  then
    [ "$QUIET" -eq 0 ] && echo "[PATCH] Added '$entry' to $cfg"
  else
    echo "[WARN] Could not safely patch instructions in $cfg. Add \"$entry\" to its \"instructions\" array manually." >&2
  fi
}

ensure_git_hooks() {
  if [ ! -e "$SCRIPT_DIR/.git" ] || [ ! -d "$SCRIPT_DIR/.githooks" ]; then
    [ "$QUIET" -eq 0 ] && echo "[SKIP] Git repo or .githooks directory not found; skipping core.hooksPath setup."
    return 0
  fi
  if ! command -v git >/dev/null 2>&1; then
    echo "[WARN] git not found; skipping core.hooksPath setup." >&2
    return 0
  fi
  current="$(git -C "$SCRIPT_DIR" config --local --get core.hooksPath 2>/dev/null || true)"
  if [ "$current" = ".githooks" ]; then
    [ "$QUIET" -eq 0 ] && echo "[OK] git core.hooksPath already configured: .githooks"
    return 0
  fi
  if git -C "$SCRIPT_DIR" config --local core.hooksPath .githooks; then
    [ "$QUIET" -eq 0 ] && echo "[HOOKS] Configured git core.hooksPath = .githooks"
  else
    echo "[ERROR] Failed to configure git core.hooksPath = .githooks" >&2
    ERRORS=$((ERRORS + 1))
  fi
}

# Primary global instruction file targets (AGENTS.md)
sync_one "$SOURCE_AGENTS" "$HOME/.claude/CLAUDE.md" "$HOME/.claude"
sync_one "$SOURCE_AGENTS" "$HOME/.codex/AGENTS.md" "$HOME/.codex"
sync_one "$SOURCE_AGENTS" "$HOME/.config/opencode/AGENTS.md" "$HOME/.config/opencode"
sync_one "$SOURCE_AGENTS" "$HOME/.copilot/copilot-instructions.md" "$HOME/.copilot"
sync_one "$SOURCE_AGENTS" "$HOME/.gemini/GEMINI.md" "$HOME/.gemini"
sync_one "$SOURCE_AGENTS" "$HOME/.codebuddy/CODEBUDDY.md" "$HOME/.codebuddy"
sync_one "$SOURCE_AGENTS" "$HOME/.pi/agent/AGENTS.md" "$HOME/.pi"
sync_one "$SOURCE_AGENTS" "$HOME/.qwen/QWEN.md" "$HOME/.qwen"
sync_one "$SOURCE_AGENTS" "$HOME/.config/kilo/AGENTS.md" "$HOME/.config/kilo"
sync_one "$SOURCE_AGENTS" "$HOME/.agents/AGENTS.md" "$HOME/.agents"
sync_one "$SOURCE_AGENTS" "$HOME/.kiro/steering/AGENTS.md" "$HOME/.kiro"
sync_one "$SOURCE_AGENTS" "$HOME/.kimi-code/AGENTS.md" "$HOME/.kimi-code"
sync_one "$SOURCE_AGENTS" "$HOME/.qoder/AGENTS.md" "$HOME/.qoder"
sync_one "$SOURCE_AGENTS" "$HOME/.vibe/AGENTS.md" "$HOME/.vibe"
sync_one "$SOURCE_AGENTS" "$HOME/.config/devin/AGENTS.md" "$HOME/.config/devin"
sync_one "$SOURCE_AGENTS" "$HOME/.gemini/config/rules/AGENTS.md" "$HOME/.gemini"
sync_one "$SOURCE_AGENTS" "$HOME/Documents/Cline/Rules/AGENTS.md" "$HOME/Documents/Cline"

# Secondary instruction file targets (deploy-defaults.md)
sync_one "$SOURCE_DEPLOY" "$HOME/.config/opencode/deploy-defaults.md" "$HOME/.config/opencode" "opencode_deploy"
sync_one "$SOURCE_DEPLOY" "$HOME/.config/kilo/deploy-defaults.md" "$HOME/.config/kilo" "kilo_deploy"
sync_one "$SOURCE_DEPLOY" "$HOME/.codebuddy/rules/deploy-defaults.md" "$HOME/.codebuddy"
sync_one "$SOURCE_DEPLOY" "$HOME/.kiro/steering/deploy-defaults.md" "$HOME/.kiro"
sync_one "$SOURCE_DEPLOY" "$HOME/.gemini/config/rules/deploy-defaults.md" "$HOME/.gemini"
sync_one "$SOURCE_DEPLOY" "$HOME/Documents/Cline/Rules/deploy-defaults.md" "$HOME/Documents/Cline"

if [ "$SKIP_CONFIG_PATCH" -eq 0 ]; then
  [ "$SYNCED_OPENCODE_DEPLOY" -eq 1 ] && ensure_json_instruction "$HOME/.config/opencode/opencode.json" "~/.config/opencode/deploy-defaults.md"
  [ "$SYNCED_KILO_DEPLOY" -eq 1 ] && ensure_json_instruction "$HOME/.config/kilo/kilo.jsonc" "~/.config/kilo/deploy-defaults.md"
fi

if [ "$SKIP_HOOK_INSTALL" -eq 0 ]; then
  ensure_git_hooks
fi

if [ "$QUIET" -eq 1 ]; then
  if [ "$UPDATED" -gt 0 ] || [ "$ERRORS" -gt 0 ]; then
    echo "[ai-rules] Synced ($MODE): Updated=$UPDATED Unchanged=$UNCHANGED Skipped=$SKIPPED Errors=$ERRORS"
  fi
else
  echo "[SUMMARY] Mode=$MODE Updated=$UPDATED Unchanged=$UNCHANGED Skipped=$SKIPPED Errors=$ERRORS"
fi

[ "$ERRORS" -eq 0 ] || exit 1
exit 0
