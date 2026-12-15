#!/usr/bin/env bash
# 맥에서만. on: 연습 폴더만 보이는 Symbio로 다시 켠다(실제 파일이 화면에 안 나온다). off: 원래대로.
# 설정 파일은 바꾸지 않고 환경 변수로만 넘긴다.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
app="$HOME/Applications/Symbio.app"
dir="${DEMO_DIR:-$HOME/SymbioDemo}"
[[ "${1:-}" == on || "${1:-}" == off ]] || { echo "사용: record_mode.sh on|off" >&2; exit 1; }
[[ -d "$app" ]] || { echo "앱이 없습니다: $app" >&2; exit 1; }
[[ "$1" == off ]] || bash "$here/make_demo_folder.sh" "$dir"
pkill -x FinderChatPreview 2>/dev/null || true
pkill -x symbio-bridge 2>/dev/null || true
sleep 2
if [[ "$1" == on ]]; then
  open -n "$app" --env "VOICE_ACTION_ALLOWED_DIRECTORIES=[\"$dir\"]"
  echo "녹화 모드: $dir 만 보입니다. 끝나면 record_mode.sh off"
else
  open "$app"; echo "원래 설정으로 켰습니다."
fi
