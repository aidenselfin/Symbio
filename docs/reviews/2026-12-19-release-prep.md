# 1.0.0 정리: 브랜치와 기능 점검 (2026-12-19)

## 브랜치 정리표

기준은 `origin/main` `d2b4c30`. "남은 커밋"은 `git cherry`로 세어 main에 같은 내용이 없는 커밋 수다.

| 브랜치 | 남은 커밋 | 판단 | 이유 |
|---|---|---|---|
| `claude/spotlight-index-search` | 2 | 살림, 합치되 기본 꺼짐 | 맥에서 재 보니 새 파일이 약 1분 늦게 잡힘 |
| `claude/share-with-summary` | 1 | 살림, 합침 | 보낼 파일에 요약 붙이기. 데모데이 피드백 |
| `docs/spotlight-positioning` | 1 | 살림, 합침 | README의 Spotlight 비교 |
| `demo/web-8787` | 83 | 살림, 한 커밋으로 합침 | 웹 체험판. 밤샘 루프 커밋이 많아 모음 |
| `t3/poster-a1-quality-stabilize` | 23 | 살림, 합침 | 실제로 출력한 최종 포스터 |
| `docs/poster-draft` | 3 | 피드백 기록만 가져옴 | 포스터는 위 브랜치가 최신 |
| `server/personal` | 84 | 따로 둠 | 개인 서버에서 지금 돌고 있는 개인용 도구. 배포 대상 아님 |
| `origin/claude/readonly-search-commands`, `origin/claude/readonly-search-live-eval-j9kqcd` | 2, 5 | 버림 | Swift 전환 전 Python 코드 |
| `origin/claude/upbeat-hypatia-oznd90` | 1 | 버림 | 없어진 Python 화면 코드 |
| `origin/claude/optimistic-mendel-8qr4lu`(PR 15), `-t6d13e`(PR 16) | 1, 1 | 버림 | 상태 문서 중간본. 이번 `status.md` 갱신이 대신함 |
| `work/demo-backend`, `t3/prepare-demo-video-kit` | 0 | main에 있음 | 최종 영상이 끝난 뒤 지움 |
| `origin/claude/` `cool-dirac-9as57g` `hangul-jamo-path-fix` `performance-tuning-cloud-9b1ea5` `project-status-report-497963` `relaxed-rubin-cajfgv` `sleepy-brahmagupta-supyw8`, `origin/filesystem_MVP` | 0 | 지워도 됨 | 모두 main에 있음 |
| 맥의 `work/keyword-gate`(푸시 안 함) | 2 | 보류 | 다르게 말한 요청은 좋아지나 안전 테스트 4건이 깨짐(`status.md`) |

"버림"과 "지워도 됨"도 아직 지우지 않았다. 지우는 일은 저장소 주인이 정한다.

## 웹 체험판 점검

실제 모델(Groq gpt-oss-120b)로 25개 항목을 3번씩 보냈다. 판정은 `web-demo/check_features.py`.

| | 고치기 전 | 고친 뒤 |
|---|---|---|
| 있는 기능 17개 | 49/51(기간으로 찾기 1/3) | 51/51 |
| 없는 기능 8개를 안 된다고 바로 알림 | 일정하지 않음 | 24/24, AI 호출 없이 바로 |

고치기 전 없는 기능의 횟수는 싣지 않는다. 처음 채점 규칙이 좁아 "지원되지 않아요" 같은 맞는 답까지 실패로 셌기 때문이다.
답 원문을 읽어 확인한 문제는 메일 요청에 "첨부해 드릴 수도 있어요"라고 한 것, 번역했다면서 빈칸만 준 것, 저장 요청을 되물은 것이다.
