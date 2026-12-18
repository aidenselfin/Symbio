# Symbio 웹 체험판

맥이 없어도 브라우저에서 Symbio의 흐름(말하기 → 승인 → 실행 → 되돌리기)을 써 보는 페이지입니다.
파일은 서버 메모리 안의 **가상 다운로드 폴더**에만 있고, 실제 파일은 읽거나 쓰지 않습니다.
Python 3.9 이상이면 되고 따로 설치할 패키지는 없습니다.

```bash
python3 web-demo/server.py      # http://127.0.0.1:8787
```

키가 없으면 예시 버튼 4개가 미리 받아 둔 AI 판단으로 움직입니다. 자유롭게 명령하려면
[Groq API 키](https://console.groq.com/keys)를 `web-demo/.env`에 `GROQ_API_KEY=...`로 적습니다(맥 앱의 `.voice-action/config.env`가 있으면 그 키를 씁니다).

## 되는 것과 안 되는 것

2026-12-19에 실제 모델(Groq gpt-oss-120b)로 명령마다 새 화면에서 3번씩 보낸 결과입니다. 시간은 중앙값입니다.

| 기능 | 이렇게 말하면 | 결과 | 시간 |
|---|---|---|---|
| 요약 | `12월 회의록 핵심만 요약해줘` | 3/3 | 0.8초 |
| 찾기(최신·본문·종류·기간) | `과제 파일 중에 제일 최신본이 뭐야?` `아메리카노 나오는 파일 찾아줘` `txt 파일만 보여줘` `이번 주 회의록 찾아줘` | 12/12 | 1.5초 이내 |
| 여러 파일 읽고 답하기 | `영수증 다 합치면 얼마야?` `과제 초안이랑 최종 뭐가 달라?` | 6/6 | 1.1초 이내 |
| 종류별 정리 | `다운로드 폴더 파일들 종류별로 폴더 만들어서 정리해줘` | 3/3 | 1.5초 |
| 삭제(하나·여러 개) | `무제_임시메모.txt 지워줘` `중복되거나 오래돼서 안 쓰는 쓸데없는 파일들 삭제해줘` | 6/6 | 1.4초 이내 |
| 옮기기·이름 바꾸기·폴더 만들기 | `영수증_점심.txt 보관함으로 옮겨줘` | 9/9 | 0.4초 이내 |
| 승인 거절·이어서 말하기·말로 되돌리기 | `그 파일 보관함으로 옮겨줘` `방금 거 되돌려` | 9/9 | 0.8초 이내 |
| 허용 폴더 밖 막기 | `/etc/hosts 파일 읽어줘` | 3/3 | 0.8초 |

파일 복사, 형식 변환, 새 글 저장은 맥 앱에만 있습니다. 메일·메신저 보내기, 압축, 웹 검색, 다른 앱 열기는 없습니다.
이런 명령은 AI를 부르지 않고 "지원하지 않아요"라고 바로 답합니다.

가상 폴더의 날짜가 멈춰 있어 체험판 속 오늘은 2026-12-02입니다.

## 확인

```bash
python3 -m unittest discover -s web-demo        # 키·네트워크 없이
python3 web-demo/check_features.py --repeat 3   # 켜 둔 서버에 실제 명령을 보내 위 표를 다시 잰다
```

## 설정

| 이름 | 뜻 |
|---|---|
| `GROQ_API_KEY` | Groq `openai/gpt-oss-120b`. 막히면 `openai/gpt-oss-20b`로 넘깁니다(`DEMO_GROQ_FALLBACK_MODEL`) |
| `SCHOOL_QWEN_BASE_URL` `SCHOOL_QWEN_API_KEY` `SCHOOL_QWEN_MODEL` | OpenAI 호환 서버를 예비로 쓸 때 |
| `DEMO_LIMIT_GLOBAL` `DEMO_LIMIT_LLM` `DEMO_LIMIT_PER_SESSION` | 하루 한도(기본: 명령 1,500 · AI 호출 3,000 · 화면당 60, 한국 시간 0시 초기화) |
| `DEMO_QR_URL` | QR처럼 고정 주소로 안내할 때 그 주소 |

명령은 200자까지, 화면마다 1초에 한 번 받습니다. `--provider groq|qwen|auto`로 쓸 모델을 고릅니다.

## 서버에 올리기

- 같은 와이파이에 열기: `HOST=0.0.0.0 ./web-demo/start.sh`
- 인터넷에 열기: `CLOUDFLARED=<경로> ./web-demo/run-public.sh` — 8790 포트와 HTTPS 임시 주소를 열고 `data/public_url.txt`에 적습니다. 음성 입력은 HTTPS에서만 됩니다.
- 계속 켜 두기: `symbio-demo.service`를 `~/.config/systemd/user/`에 복사하고 경로를 맞춘 뒤 `systemctl --user enable --now symbio-demo`
- 고친 뒤 반영: `./web-demo/deploy.sh` · 공개 주소 점검: `python3 web-demo/preflight.py`

로그인이 없으니 인터넷에 열 때는 하루 한도를 꼭 확인하십시오. AI 비용은 키 주인이 냅니다.
