#!/usr/bin/env bash
# 시연 대본 모드에서 다음 녹음이 몇 번째 장면(1부터)의 말로 전사될지 정한다. 다시 찍을 때 쓴다.
# 장면: 1 방금 받은 사진 png로, 2 정치학특강 파일 묶기, 3 지난주 회의록 찾기
set -euo pipefail
[[ "${1:-}" =~ ^[1-9][0-9]*$ ]] || { sed -n '2,3p' "$0"; exit 1; }
printf '%s\n' "$1" > "$HOME/.symbio-demo-cursor"; echo "다음 녹음 = $1번 장면"
