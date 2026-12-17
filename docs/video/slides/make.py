# 포스터(docs/poster) 내용을 16:9 슬라이드 5장으로 다시 짠다. make.py 출력폴더
import sys, pathlib, subprocess, glob, os
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
shots = pathlib.Path(__file__).resolve().parents[2] / "poster" / "screenshots"
css = """<meta charset=utf-8><style>
*{margin:0;padding:0;box-sizing:border-box}body{width:1920px;height:1080px;overflow:hidden;background:#F6F9FC;color:#0F172A;
font-family:'Pretendard','Apple SD Gothic Neo','Noto Sans CJK KR','NanumGothic',sans-serif;word-break:keep-all}
.hero{width:100%;height:100%;background:linear-gradient(120deg,#0F2347,#17376B 55%,#0773A0);color:#fff;padding:0 140px;display:flex;flex-direction:column;justify-content:center}
h1{font-size:210px;line-height:1}h1 small{font-size:80px;color:#7DD3FC;margin-left:36px}
h2{font-size:84px;padding:80px 100px 0}.lead{font-size:66px;margin:50px 0 70px;font-weight:700}
.chips{display:flex;gap:28px}.chips b{font-size:40px;padding:22px 40px;border-radius:60px;background:#ffffff22;border:2px solid #ffffff44}
.row{display:flex;gap:44px;padding:80px 100px}
.card{flex:1;background:#fff;border:2px solid #D6E1EE;border-top:14px solid var(--c);border-radius:32px;padding:56px 44px;height:720px;display:flex;flex-direction:column}
.card em{font-style:normal;font-size:40px;color:var(--c);font-weight:800}.card h3{font-size:60px;margin:20px 0 auto}
.demo{font-size:42px;font-weight:700;background:#F1F5F9;border-radius:22px;padding:40px 30px;line-height:1.6;margin-bottom:40px}.card p{font-size:40px;color:#475569;line-height:1.5}
.split{display:flex;gap:90px;padding:60px 100px;align-items:center;height:880px}.split img{height:820px;border-radius:24px;box-shadow:0 24px 70px #0F172A33}
.points div{font-size:52px;font-weight:700;margin:34px 0;padding-left:34px;border-left:12px solid #0284C7;line-height:1.4}
.nums{display:grid;grid-template-columns:1fr 1fr;gap:44px;padding:70px 100px}.num{background:#0F2347;color:#fff;border-radius:32px;padding:56px 60px;height:360px}
.num b{font-size:140px;color:#7DD3FC;display:block;line-height:1.2}.num span{font-size:44px}
</style>"""
def card(c, step, title, demo, text):
    return f'<div class=card style="--c:{c}"><em>{step}</em><h3>{title}</h3><div class=demo>{demo}</div><p>{text}</p></div>'
def split(title, img, points):
    pts = "".join(f"<div>{p}</div>" for p in points)
    return f'<h2>{title}</h2><div class=split><img src="{(shots/img).as_uri()}"><div class=points>{pts}</div></div>'
pages = [
 '<div class=hero><h1>Symbio<small>Voice-Action AI</small></h1><div class=lead>말하면, 승인한 것만 실행하는 Mac 비서</div>'
 '<div class=chips><b>⌥ 눌러 말하기</b><b>끌어 넣기</b><b>미리 보고 승인</b><b>한 번에 되돌리기</b></div></div>',
 '<h2>끌어다 놓고, 말하고, 끌어다 보낸다</h2><div class=row>'
 + card('#0284C7','① 넣기','파일을 끌어다 놓기','회의록.md → Symbio','놓은 파일 하나만 대상이 됩니다')
 + card('#059669','② 시키기','말로 시키고 승인','⌥ “세 줄로 요약해서 저장해줘”','바꾸는 일은 승인한 뒤에만')
 + card('#7C3AED','③ 보내기','결과 칩 끌어 넣기','summary.md → 메일 · 메신저','원본은 그대로, 복사만')
 + '</div>',
 split('모호하면 고르지 않고 묻는다','symbio-screen-input.png',['비슷한 파일이 여럿이면 번호로 선택','지정한 폴더 안에서만 동작']),
 split('실행 전에 보고, 되돌릴 수 있다','symbio-screen-approval.png',['원본과 목적지를 먼저 보여 줌','승인해야 실행','Undo로 원위치']),
 '<h2>지금까지의 결과</h2><div class=nums>'
 '<div class=num><b>76 → 88%</b><span>실제 모델 평가 성공률 (지침 57% 줄임)</span></div>'
 '<div class=num><b>17 → 0건</b><span>불필요한 되묻기</span></div>'
 '<div class=num><b>코드 강제</b><span>허용 폴더 · 1회용 승인 · Undo</span></div>'
 '<div class=num><b>675개</b><span>자동 테스트 통과</span></div></div>',
]
found = glob.glob('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome') or sorted(
    glob.glob(os.path.expanduser('~/.cache/ms-playwright/chromium-*/chrome-linux*/chrome')))
chrome = found[-1]
for i, body in enumerate(pages, 1):
    html = out / f"a{i}.html"; html.write_text(css + body, encoding="utf-8")
    subprocess.run([chrome, "--headless", "--no-sandbox", "--hide-scrollbars", "--window-size=1920,1080",
                    "--allow-file-access-from-files", f"--screenshot={out}/a{i}.png", html.as_uri()], check=True, capture_output=True)
