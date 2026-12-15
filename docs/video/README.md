# 최종 영상: 내일 할 일

터미널에서 `cd ~/Projects/Symbio && git pull` 뒤에:

1. **녹음**: [대본](shot-list.md) 내레이션을 읽고, 아이폰 음성 메모 → AirDrop → 맥 `~/Downloads`.
2. **녹화 모드**: `scripts/video/record_mode.sh on` (가짜 파일만 보임, 방해금지 켜기, 카카오톡은 나와의 채팅만).
3. **녹화**: ⌘⇧5 → 전체 화면 녹화(마이크 끔)로 장면마다 하나씩, `~/Movies/Symbio-최종영상-클립/`에 `01.mov`~`06.mov`. 끝나면 `record_mode.sh off`.
4. **합치기**: `scripts/video/assemble.sh ~/Movies/Symbio-최종영상-클립 ~/Downloads/녹음파일.m4a ~/Desktop/symbio-demo.mp4`

장면별로 따로 녹음했다면 `01.m4a`~`06.m4a`를 한 폴더에 넣고 녹음파일 자리에 폴더를 준다(길이가 자동으로 맞는다).

참고: 1080p mp4 + 같은 이름의 `.srt`. 자막은 켜고 끄는 방식이다(맥 ffmpeg에 자막 새기기 기능이 없음). YouTube에는 `.srt`를 올리면 된다.
