#!/usr/bin/env bash
# ============================================================
# Godot 4.7 本地/云端无头体检脚本（macOS / Linux）
# 读取 GODOT_BIN、.godot_path.local 或 PATH 中的 godot，
# 运行无头编辑器校验项目是否有脚本或资源报错。
# ============================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LOCAL_PATH_FILE="$PROJECT_ROOT/.godot_path.local"

resolve_godot() {
  if [ -n "${GODOT_BIN:-}" ] && [ -x "$GODOT_BIN" ]; then
    echo "$GODOT_BIN"
    return 0
  fi

  if [ -f "$LOCAL_PATH_FILE" ]; then
    while IFS= read -r raw_line || [ -n "$raw_line" ]; do
      line="$(printf '%s' "$raw_line" | tr -d '\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/^"//;s/"$//;s/^'\''//;s/'\''$//')"
      if [ -n "$line" ] && [ "${line#\#}" = "$line" ]; then
        if [ -x "$line" ]; then
          echo "$line"
          return 0
        else
          echo "⚠️  .godot_path.local 中的路径不可执行或不存在：$line" >&2
        fi
      fi
    done < "$LOCAL_PATH_FILE"
  fi

  for cmd in godot godot4; do
    if command -v "$cmd" >/dev/null 2>&1; then
      command -v "$cmd"
      return 0
    fi
  done

  return 1
}

GODOT_EXE="$(resolve_godot || true)"
if [ -z "$GODOT_EXE" ]; then
  echo "❌ 找不到 Godot 4.7 可执行文件！" >&2
  echo "请把本机 Godot 4.7 路径写入项目根目录的 .godot_path.local，或将 godot 加入 PATH。" >&2
  exit 1
fi

LOG_FILE="$(mktemp "${TMPDIR:-/tmp}/godot_validate_XXXXXX.log")"
STDOUT_FILE="$(mktemp "${TMPDIR:-/tmp}/godot_validate_out_XXXXXX.log")"
cleanup() {
  rm -f "$LOG_FILE" "$STDOUT_FILE"
}
trap cleanup EXIT

echo "🔍 正在使用 Godot 进行无头体检..."
echo "   引擎路径：$GODOT_EXE"
echo "   项目目录：$PROJECT_ROOT"

# 首次克隆（尚无 .godot/imported 缓存）时先导入字体与图片资源，避免自定义字体预加载误报
if [ ! -d "$PROJECT_ROOT/.godot/imported" ]; then
  echo "   检测到首次运行（尚无 .godot/imported 缓存），正在初始化导入资源..."
  "$GODOT_EXE" --headless --import --path "$PROJECT_ROOT" >/dev/null 2>&1 || true
fi

set +e
"$GODOT_EXE" --headless --editor --quit-after 1 --path "$PROJECT_ROOT" --log-file "$LOG_FILE" >"$STDOUT_FILE" 2>&1
EXIT_CODE=$?
set -e

COMBINED="$(cat "$LOG_FILE" "$STDOUT_FILE" 2>/dev/null || true)"
ERROR_LINES="$(printf '%s\n' "$COMBINED" | grep -E '(^|[[:space:]])(SCRIPT ERROR:|Parse Error:|ERROR:|Failed to load|Cannot load)' | grep -v 'Unreferenced static string' || true)"

if [ "$EXIT_CODE" -ne 0 ] || [ -n "$ERROR_LINES" ]; then
  echo ""
  echo "❌ 无头体检未通过！（退出码：$EXIT_CODE）" >&2
  echo "---- 错误详情 ----" >&2
  if [ -n "$ERROR_LINES" ]; then
    printf '%s\n' "$ERROR_LINES" >&2
  else
    printf '%s\n' "$COMBINED" >&2
  fi
  echo "------------------" >&2
  echo "请先修复以上报错并重新运行体检，确认 0 报错后再提交推送。" >&2
  exit 1
fi

echo "✅ 无头体检通过：0 报错！（退出码：0）"
exit 0
