# 최종 영상: 할 일 (슬라이드 녹음 + 깔끔한 데모)

구성은 [shot-list.md](shot-list.md), 말할 거리는 [말할-거리.md](말할-거리.md).

1. **슬라이드 녹음 3개** (`01`, `07`, `08`): 기존 슬라이드를 열고 ⌘⇧5 → 전체 화면 녹화, **옵션에서 마이크를 맥 내장으로**. 넘기면서 생각을 말한다. 틀려도 이어서 말하고 나중에 자른다.
2. **데모 녹화 5개** (`02`~`06`): 먼저 `scripts/video/record_mode.sh on`(가짜 파일만 보임)과 방해금지. 같은 방식(마이크 켬)으로, 명령을 말하고 한마디 덧붙인다. 끝나면 `record_mode.sh off`.
3. 클립을 `~/Movies/Symbio-최종영상-클립/`에 `01.mov`~`08.mov`로 둔다.
4. **합치기**: `scripts/video/assemble.sh ~/Movies/Symbio-최종영상-클립 - ~/Desktop/symbio-final.mp4` (또는 저에게 "합쳐").

결과: 1080p mp4 + `.srt`(데모 자막, YouTube에 올리면 켜고 끌 수 있음). 먼저 `cd ~/Projects/Symbio && git pull`.
