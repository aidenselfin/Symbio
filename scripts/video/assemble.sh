#!/usr/bin/env bash
# 클립(01.mov, 02.mov …)을 순서대로 잇고 내레이션을 얹어 1080p mp4와 SRT를 만든다.
# 사용: assemble.sh <클립 폴더> <내레이션 파일 또는 폴더> [결과.mp4]
#  - 내레이션이 폴더면 01.m4a ↔ 01.mov 처럼 번호로 짝짓는다(말이 길면 마지막 화면을 멈춰 늘림).
#    짝이 없는 클립은 연기 장면으로 보고 원래 소리를 그대로 둔다.
#  - 내레이션 자리에 - 를 주면 클립 소리를 그대로 이어 붙인다(말하면서 녹화한 경우).
#  - 파일 하나면 영상 전체에 얹는다(말이 길면 마지막 화면을 늘림).
#  - 자막 문장은 captions.tsv(번호<TAB>문장). CAPTIONS=다른파일, ORIG_VOL=0.15(원본 소리).
set -euo pipefail
export LC_ALL="${LC_ALL:-en_US.UTF-8}"
[[ $# -ge 2 ]] || { sed -n '2,8p' "$0"; exit 1; }
clips_dir="$1"; narration="$2"; out="${3:-symbio-demo.mp4}"
captions="${CAPTIONS:-$(cd "$(dirname "$0")" && pwd)/captions.tsv}"
orig_vol="${ORIG_VOL:-0.15}"
FF=(ffmpeg -nostdin -hide_banner -loglevel error -y)
if [[ "$narration" == "-" ]]; then narration=""; orig_vol=1; fi  # "-" = 내레이션 없이 클립 소리 그대로
[[ -z "$narration" || -e "$narration" ]] || { echo "내레이션이 없습니다: $narration" >&2; exit 1; }
work="$(mktemp -d)"; trap 'rm -rf -- "$work"' EXIT

dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
has_audio() { [[ -n "$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$1")" ]]; }
max() { awk -v a="$1" -v b="$2" 'BEGIN{printf "%.3f", (a>b)?a:b}'; }
stamp() { awk -v t="$1" 'BEGIN{ms=int(t*1000+0.5); printf "%02d:%02d:%02d,%03d", ms/3600000, ms/60000%60, ms/1000%60, ms%1000}'; }

clips=()
while IFS= read -r f; do clips+=("$f"); done < <(find "$clips_dir" -maxdepth 1 -type f \( -iname '*.mov' -o -iname '*.mp4' -o -iname '*.m4v' -o -iname '*.mkv' \) | sort)
[[ ${#clips[@]} -gt 0 ]] || { echo "클립이 없습니다: $clips_dir" >&2; exit 1; }

# render <영상> <내레이션 또는 ""> <길이> <원본 볼륨> <출력>
render() {
  local in="$1" voice="$2" len="$3" vol="$4" dst="$5"
  local args=(-i "$in") a0="0:a" n=1
  if ! has_audio "$in"; then args+=(-f lavfi -t "$len" -i anullsrc=r=48000:cl=stereo); a0="$n:a"; n=$((n+1)); fi
  local af="[$a0]aresample=48000,volume=$vol,apad[orig]"
  if [[ -n "$voice" ]]; then
    args+=(-i "$voice")
    af="$af;[$n:a]aresample=48000,aformat=channel_layouts=stereo,apad[voice];[orig][voice]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[a]"
  else
    af="$af;[orig]anull[a]"
  fi
  "${FF[@]}" "${args[@]}" -filter_complex \
    "[0:v]scale=1920:1080:force_original_aspect_ratio=decrease,pad=1920:1080:(ow-iw)/2:(oh-ih)/2,setsar=1,fps=30,tpad=stop_mode=clone:stop_duration=$len,format=yuv420p[v];$af" \
    -map '[v]' -map '[a]' -t "$len" -c:v libx264 -preset medium -crf 20 -c:a aac -b:a 192k -ar 48000 -ac 2 "$dst"
}

srt="${out%.*}.srt"; : > "$srt"; : > "$work/list.txt"
start=0; i=0; cue=0
for clip in "${clips[@]}"; do
  i=$((i+1)); name="$(basename "$clip")"; key="${name%%[!0-9]*}"
  # 번호로 시작하지 않는 이름(화면 기록 2026-…)은 이름순 차례를 번호로 쓴다. 날짜(2026…)도 번호가 아니다.
  [[ ${#key} -ge 1 && ${#key} -le 2 ]] || key="$(printf %02d "$i")"
  len="$(dur "$clip")"; voice=""
  if [[ -d "$narration" ]]; then
    voice="$(find "$narration" -maxdepth 1 -type f -name "${key}[!0-9]*" | sort | head -1)"
    if [[ -n "$voice" ]]; then len="$(max "$len" "$(dur "$voice")")"; fi
  fi
  # 폴더 방식에서 내레이션이 없는 클립은 연기 장면으로 보고 원래 소리를 그대로 둔다.
  vol="$orig_vol"
  if [[ -d "$narration" && -z "$voice" ]]; then vol=1; fi
  seg="$work/$(printf %03d "$i").mp4"
  render "$clip" "$voice" "$len" "$vol" "$seg"
  echo "file '$seg'" >> "$work/list.txt"
  len="$(dur "$seg")"; end="$(awk -v a="$start" -v b="$len" 'BEGIN{printf "%.3f", a+b}')"
  text="$([[ -f "$captions" ]] && awk -F'\t' -v k="$key" '$1==k{print $2}' "$captions" || true)"
  if [[ -n "$text" ]]; then
    cue=$((cue+1)); printf '%d\n%s --> %s\n%s\n\n' "$cue" "$(stamp "$start")" "$(stamp "$end")" "$text" >> "$srt"
  fi
  start="$end"
done
"${FF[@]}" -f concat -safe 0 -i "$work/list.txt" -c copy "$work/joined.mp4"

if [[ -f "$narration" ]]; then
  total="$(max "$(dur "$work/joined.mp4")" "$(dur "$narration")")"
  render "$work/joined.mp4" "$narration" "$total" "$orig_vol" "$work/mixed.mp4"
  mv "$work/mixed.mp4" "$work/joined.mp4"
fi

if [[ -s "$srt" ]]; then  # 자막은 켜고 끌 수 있는 트랙으로 넣는다(libass 불필요)
  "${FF[@]}" -i "$work/joined.mp4" -i "$srt" -map 0 -map 1 -c copy -c:s mov_text -metadata:s:s:0 language=kor -movflags +faststart "$out"
else
  rm -f -- "$srt"; "${FF[@]}" -i "$work/joined.mp4" -c copy -movflags +faststart "$out"
fi
echo "완료: $out ($(dur "$out")초)"
