#!/usr/bin/env sh
[ "${AI_RULES_SKIP_HOOK:-0}" = "1" ] && exit 0

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"
if [ -z "$REPO_ROOT" ]; then
  SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
  REPO_ROOT="$(dirname -- "$SCRIPT_DIR")"
fi

UNAME_S="$(uname -s 2>/dev/null || echo "")"
case "$UNAME_S" in
  MINGW*|MSYS*|CYGWIN*)
    if command -v cygpath >/dev/null 2>&1; then
      WIN_SCRIPT="$(cygpath -w "$REPO_ROOT/link.ps1")"
    else
      WIN_SCRIPT="$REPO_ROOT/link.ps1"
    fi
    if [ -f "$REPO_ROOT/link.ps1" ] && command -v powershell.exe >/dev/null 2>&1; then
      powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$WIN_SCRIPT" -SkipHookInstall -SkipConfigPatch -Quiet || \
        echo "[ai-rules] WARN: auto-sync failed (run link.ps1 manually)" >&2
    fi
    ;;
  *)
    if [ -f "$REPO_ROOT/sync.sh" ]; then
      sh "$REPO_ROOT/sync.sh" --skip-hook-install --skip-config-patch --quiet || \
        echo "[ai-rules] WARN: auto-sync failed (run sync.sh manually)" >&2
    fi
    ;;
esac
exit 0
