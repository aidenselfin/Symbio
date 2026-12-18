"""네트워크·AI 키 없이 도는 확인: python3 -m unittest discover -s web-demo"""
import os
import re
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import server


class UnsupportedTests(unittest.TestCase):
    def test_missing_features_are_named(self):
        for text, name in [
            ("회의록 요약해서 요약.txt로 저장해줘", "새 글 저장"), ("회의록_12월.txt 내용을 영어로 바꿔줘", "새 글 저장"),
            ("메모 새로 만들어줘", "새 글 저장"), ("과제_최종.txt 복사본 하나 만들어줘", "파일 복사"), ("과제 복사해줘", "파일 복사"),
            ("강의계획서 pdf를 워드로 변환해줘", "형식 변환"), ("과제_최종.txt pdf로 바꿔줘", "형식 변환"),
            ("과제_최종.txt 교수님께 메일로 보내줘", "메일"), ("회의록 요약해서 카톡으로 보내줘", "메일"),
            ("과제 파일들 zip으로 압축해줘", "압축"), ("네이버에서 날씨 검색해줘", "웹"), ("카카오톡 열어줘", "다른 앱"),
        ]:
            hit = server.unsupported_by_command(text)
            self.assertTrue(hit and hit[0].startswith(name), f"{text} -> {hit}")

    def test_supported_commands_reach_the_model(self):
        for text in [
            "12월 회의록 핵심만 요약해줘", "과제 파일 중에 제일 최신본이 뭐야?", "영수증 다 합치면 얼마야?", "회의록_12월.txt 보여줘",
            "회의록_12월.txt 열어줘", "메모 열어줘", "다운로드 폴더 파일들 종류별로 폴더 만들어서 정리해줘", "기말자료 폴더 만들어줘",
            "과제_초안.txt 이름을 과제_1차.pdf로 바꿔줘", "압축 파일 지워줘", "zip 파일 지워줘", "복사본 지워줘", "중복 사본 삭제해줘",
            "pdf 파일만 보여줘", "한글 파일 찾아줘", "저장된 파일 중 제일 큰 거", "인터넷 강의 자료 찾아줘", "메일 관련 파일 있어?",
            "변환하지 말고 요약만 해줘", "영수증_점심.txt 보관함으로 옮겨줘", "크롬 설치 파일 지워줘", "슬랙 설치 파일 있어?",
        ]:
            self.assertIsNone(server.unsupported_by_command(text), text)

    def test_pending_approval_survives(self):
        s = server.DemoSession("t")
        s.pending = {"summary": "x"}
        self.assertEqual(server.run_agent_turn(s, "카카오톡 열어줘")["pending"], {"summary": "x"})


class DemoDateTests(unittest.TestCase):
    def test_this_week_never_goes_empty(self):
        names = {os.path.basename(p) for p in server._period_paths(server.initial_fs(), "이번 주 회의록 찾아줘")}
        self.assertIn("회의록_12월.txt", names)
        self.assertNotIn("회의록_11월.txt", names)

    def test_no_file_is_newer_than_demo_today(self):
        for path, meta in server.initial_fs().items():
            self.assertLessEqual(meta["mtime"][:10], server.DEMO_TODAY.isoformat(), path)


class NoKeyTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        for p in (mock.patch.object(server, "load_qwen_env", return_value={}),
                  mock.patch.object(server, "DATA_DIR", Path(self.tmp.name))):
            p.start()
            self.addCleanup(p.stop)

    def test_every_example_button_works(self):
        html = (server.HERE / "index.html").read_text(encoding="utf-8")
        prompts = re.findall(r'class="quick-pill" data-prompt="([^"]+)"', html)
        self.assertEqual(len(prompts), 4)
        for text in prompts:
            r = server.run_agent_turn(server.DemoSession("t"), text)
            self.assertTrue(r["reply"], text)
            self.assertIn("AI 키 없음", r["used_model"])

    def test_other_commands_explain_why(self):
        with self.assertRaises(server.NoModelError) as e:
            server.run_agent_turn(server.DemoSession("t"), "영수증 다 합치면 얼마야?")
        self.assertIn("예시 버튼", server.user_error(e.exception)[0])


class BoundaryTests(unittest.TestCase):
    def test_outside_downloads_is_blocked(self):
        for raw in ("/etc/hosts", "../secret", "~/Desktop/a.txt", "/Downloads/../etc/hosts", "/Users/me/Documents/a"):
            self.assertIsNone(server.normalize_virtual_path(raw)[0], raw)
        self.assertEqual(server.normalize_virtual_path("/Users/me/Downloads/a.txt")[0], "/Downloads/a.txt")


if __name__ == "__main__":
    unittest.main()
