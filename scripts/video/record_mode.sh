#!/usr/bin/env bash
# 맥에서만. on: 연습 폴더만 보이는 Symbio로 다시 켠다(실제 파일이 화면에 안 나온다).
#   demo: on + 모델 답을 시연 대본(demo-script.json)대로 고정하고, 조용해도 녹음이 전사된 것처럼 한다. off: 원래대로.
# 설정 파일은 바꾸지 않고 환경 변수로만 넘긴다.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
app="$HOME/Applications/Symbio.app"
# 시연 모드는 AirDrop이 떨어지는 다운로드 폴더에서 바로 한다.
if [[ "${1:-}" == demo ]]; then dir="${DEMO_DIR:-$HOME/Downloads}"; else dir="${DEMO_DIR:-$HOME/SymbioDemo}"; fi
[[ "${1:-}" == on || "${1:-}" == demo || "${1:-}" == off ]] || { echo "사용: record_mode.sh on|demo|off" >&2; exit 1; }
[[ -d "$app" ]] || { echo "앱이 없습니다: $app" >&2; exit 1; }
if [[ "$1" == off ]]; then
  bash "$here/make_demo_folder.sh" "$HOME/Downloads" clean
else
  bash "$here/make_demo_folder.sh" "$dir"
fi
pkill -x FinderChatPreview 2>/dev/null || true
pkill -x symbio-bridge 2>/dev/null || true
sleep 2
if [[ "$1" == demo ]]; then
  open -n "$app" --env "VOICE_ACTION_ALLOWED_DIRECTORIES=[\"$dir\"]" \
    --env "SYMBIO_DEMO_SCRIPT=$here/demo-script.json" --env SYMBIO_DEMO_VOICE=1
  echo "시연 대본 모드: $dir 에서 하고 답은 대본대로입니다. 끝나면 record_mode.sh off"
elif [[ "$1" == on ]]; then
  open -n "$app" --env "VOICE_ACTION_ALLOWED_DIRECTORIES=[\"$dir\"]"
  echo "녹화 모드: $dir 만 보입니다. 끝나면 record_mode.sh off"
else
  open "$app"; echo "원래 설정으로 켰습니다."
fi
