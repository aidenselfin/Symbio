# 최종 영상: 내일 할 일

터미널에서 `cd ~/Projects/Symbio && git pull` 뒤에:

1. **연기 촬영·녹음**: [대본](shot-list.md)의 연기 장면은 아이폰 가로 촬영, 화면 장면 내레이션은 음성 메모(`03.m4a` 식 번호). 모두 AirDrop → 맥 `~/Downloads`.
2. **녹화 모드**: `scripts/video/record_mode.sh on` (가짜 파일만 보임, 방해금지 켜기, 카카오톡은 나와의 채팅만).
3. **녹화**: ⌘⇧5 → 전체 화면 녹화(마이크 끔)로 화면 장면마다 하나씩. 아이폰 클립과 함께 `~/Movies/Symbio-최종영상-클립/`에 `01.mov`~`15.mov`. 끝나면 `record_mode.sh off`.
4. **합치기**: 내레이션 m4a를 `~/Movies/Symbio-내레이션/`에 모으고 `scripts/video/assemble.sh ~/Movies/Symbio-최종영상-클립 ~/Movies/Symbio-내레이션 ~/Desktop/symbio-demo.mp4`

참고: 1080p mp4 + 같은 이름의 `.srt`. 자막은 켜고 끄는 방식이다(맥 ffmpeg에 자막 새기기 기능이 없음). YouTube에는 `.srt`를 올리면 된다.
