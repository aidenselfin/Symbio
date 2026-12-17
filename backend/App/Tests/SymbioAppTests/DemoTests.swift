import Foundation
import SymbioCore
import SymbioPlanner
import Testing
@testable import SymbioApp

private func script() throws -> DemoScript {
    try DemoScript(JSON.parse("""
    {"scenes": [
      {"say": "회의록 찾아 줘", "turns": [
        {"calls": [{"name": "local__find_files", "args": {"keywords": ["회의록"], "after": "{week_ago}"}}]},
        {"text": "{dir}/회의록.md 입니다."}]},
      {"say": "지워 줘", "turns": [{"text": "지웠어요."}]}
    ]}
    """), folder: "/demo", today: Date(timeIntervalSince1970: 1_766_000_000))
}

@Test func demoModelAnswersByTheLastSceneAndCountsTurnsAfterIt() async throws {
    let model = DemoModel(try script())
    let ask: JSON = ["role": "user", "content": "직전 대화: 지워 줘\n\n회의록 찾아 줘"]
    let first = try await model.generate([ask], [])
    #expect(first.toolCalls.map(\.name) == ["local__find_files"])
    let args = try JSON.parse(first.toolCalls[0].arguments)
    #expect(args["after"]?.stringValue?.hasPrefix("2025-12-") == true)
    let again = try await model.generate(
        [ask, ["role": "assistant", "content": ""], ["role": "tool", "content": "[]"]], [])
    #expect(again.text == "/demo/회의록.md 입니다.")
    // 같은 말을 다시 하면 처음부터 답한다.
    let retake = try await model.generate(
        [ask, ["role": "assistant", "content": "끝"], ask], [])
    #expect(retake.toolCalls.count == 1)
}

@Test func demoModelDoesNotCallToolsForUnscriptedSpeech() async throws {
    let turn = try await DemoModel(try script()).generate([["role": "user", "content": "아무 말"]], [])
    #expect(turn.toolCalls.isEmpty)
}

@Test func demoVoiceReadsScenesInOrderAndHonorsTheCursorFile() async throws {
    let file = NSTemporaryDirectory() + "demo-cursor-\(UUID().uuidString)"
    let voice = DemoVoice(try script(), cursorFile: file, delay: .milliseconds(1))
    let clip = URL(fileURLWithPath: "/dev/null")
    #expect(try await voice.transcribe(clip, "k") == "회의록 찾아 줘")
    #expect(try await voice.transcribe(clip, "k") == "지워 줘")
    try "1".write(toFile: file, atomically: true, encoding: .utf8)
    #expect(try await voice.transcribe(clip, "k") == "회의록 찾아 줘")
    #expect(!FileManager.default.fileExists(atPath: file))
}
