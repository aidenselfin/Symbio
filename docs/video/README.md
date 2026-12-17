# 최종 영상: 할 일 (슬라이드 녹음 + 깔끔한 데모)

구성은 [shot-list.md](shot-list.md), 말할 거리는 [말할-거리.md](말할-거리.md).

1. **슬라이드 녹음 3개** (`01`, `07`, `08`): 기존 슬라이드를 열고 ⌘⇧5 → 전체 화면 녹화, **옵션에서 마이크를 맥 내장으로**. 넘기면서 생각을 말한다. 틀려도 이어서 말하고 나중에 자른다.
2. **데모 녹화 5개** (`02`~`06`): `scripts/video/record_mode.sh demo`(가짜 파일만 보이고 답이 대본대로 고정됨)와 방해금지. ⌥를 2초 눌렀다 떼면 말한 것처럼 전사 문구가 뜬다(조용해도 됨). 같은 장면을 다시 찍을 때는 `scripts/video/demo_voice.sh 번호`(1 찾기, 2 요약, 3 hwpx→pdf, 4 묶기, 5 삭제, 6 공지). 끝나면 `record_mode.sh off`.
   영상에 "고정 응답으로 재현한 시연"이라고 한 줄 밝힌다.
3. 클립을 `~/Movies/Symbio-최종영상-클립/`에 `01.mov`~`08.mov`로 둔다.
4. **합치기**: `scripts/video/assemble.sh ~/Movies/Symbio-최종영상-클립 - ~/Desktop/symbio-final.mp4` (또는 저에게 "합쳐").

결과: 1080p mp4 + `.srt`(데모 자막, YouTube에 올리면 켜고 끌 수 있음). 먼저 `cd ~/Projects/Symbio && git pull`.
