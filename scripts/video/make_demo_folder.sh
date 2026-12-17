#!/usr/bin/env bash
# 녹화용 가짜 파일 폴더를 만든다. 사용: make_demo_folder.sh [대상 폴더]
# 다시 실행하면 처음 상태로 되돌린다(이 스크립트가 만든 폴더만 지운다).
set -euo pipefail
dir="${1:-$HOME/SymbioDemo}"
marker="$dir/.symbio-demo"
# 다운로드 폴더에서는 폴더를 지우지 않는다. 내가 새로 만든 파일 이름만 적어 두고 그것만 치운다.
shared=""; [[ "$dir" == "$HOME/Downloads" ]] && shared=1
manifest="$HOME/.symbio-demo-downloads"
clean_shared() {
  [[ -f "$manifest" ]] || return 0
  while IFS= read -r name; do rm -f -- "$dir/$name" "$dir/정치학특강_과제/$name"; done < "$manifest"
  rmdir "$dir/정치학특강_과제" 2>/dev/null || true
  rm -f -- "$manifest"
}
if [[ "${2:-}" == clean ]]; then [[ -z "$shared" ]] || clean_shared; exit 0; fi
if [[ -z "$shared" && -e "$dir" && ! -f "$marker" ]]; then
  echo "중단: $dir 는 이 스크립트가 만든 폴더가 아닙니다." >&2; exit 1
fi
if [[ -n "$shared" ]]; then
  clean_shared
else
  rm -rf -- "$dir"; mkdir -p "$dir/회의록" "$dir/발표"; touch "$marker"
fi

ago() { date -v-"$1"d +%Y%m%d%H%M 2>/dev/null || date -d "$1 days ago" +%Y%m%d%H%M; }
put() {
  local name="$1"
  if [[ -n "$shared" ]]; then
    name="${name##*/}"  # 다운로드 폴더에서는 하위 폴더 없이 바로 둔다
    if [[ "$name" == 동아리_* || "$name" == 장보기.txt || "$name" == 발표자료.txt ]]; then return 0; fi
    if [[ -e "$dir/$name" ]]; then echo "이미 있어 그대로 둠: $name"; return 0; fi
    echo "$name" >> "$manifest"
  fi
  local path="$dir/$name"; printf '%s\n' "$3" > "$path"; touch -t "$(ago "$2")" "$path"
}

put "회의록/팀회의_회의록.txt" 6 "# 팀 회의록
- 참석: 가온, 나래, 다솜
- 발표는 다음 주 수요일 3시, 발표자는 나래
- 설문 응답은 금요일까지 40건 모으기"
put "회의록/동아리_회의록.txt" 34 "# 동아리 회의록
- 축제 부스 위치 확정"
put "정치학특강_읽기자료.txt" 5 "민주주의와 숙의에 관한 읽기 자료"
put "정치학특강_발제문.txt" 4 "이번 주 발제문 초안"
put "정치학특강_보고서_초안.txt" 3 "보고서 1차 초안"
put "정치학특강_보고서_최종.txt" 1 "보고서 최종본"
put "장보기.txt" 1 "우유, 계란"
put "발표/발표자료.txt" 3 "발표 자료 개요"
# 아이폰에서 AirDrop으로 받은 사진 대신 쓸 연습용 HEIC(맥에서만 만들어진다)
if [[ -z "$shared" ]] && command -v sips >/dev/null 2>&1; then
  python3 - "$dir/.demo.png" <<'PY'
import struct, sys, zlib
w = h = 64
raw = b"".join(b"\x00" + b"".join(bytes([40 + x * 3 % 200, 120, 200 - y * 3 % 150]) for x in range(w)) for y in range(h))
def chunk(tag, data):
    c = struct.pack(">I", len(data)) + tag + data
    return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
open(sys.argv[1], "wb").write(png)
PY
  sips -s format heic "$dir/.demo.png" --out "$dir/연습사진.heic" >/dev/null 2>&1 || true
  rm -f "$dir/.demo.png"
fi
echo "만듦: $dir"
