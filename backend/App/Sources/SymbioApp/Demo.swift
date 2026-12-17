import Foundation
import SymbioCore
import SymbioPlanner

/// 시연 대본: 사용자가 한 말마다 모델이 할 답(도구 호출·마지막 문장)을 미리 적어 둔다.
/// 도구 실행·승인·미리보기·되돌리기는 진짜 코드가 하고, 바뀌는 것은 모델 답뿐이다.
/// 환경 변수 `SYMBIO_DEMO_SCRIPT`가 있을 때만 쓴다(`docs/video/README.md`). 대본에 없는 말에는 도구를 부르지 않는다.
public struct DemoScript: Sendable {
    public struct Scene: Sendable {
        public let say: String
        public let turns: [JSON]
    }

    public let scenes: [Scene]
    let folders: [String]

    /// `{dir}`(허용 폴더), `{today}`, `{week_ago}`(9일 전, yyyy-MM-dd)를 채운다.
    public init(_ source: JSON, folder: String, latestFolders: [String]? = nil, today: Date = Date()) throws {
        let day = DateFormatter()
        day.dateFormat = "yyyy-MM-dd"
        day.locale = Locale(identifier: "en_US_POSIX")
        let weekAgo = Calendar.current.date(byAdding: .day, value: -9, to: today) ?? today
        func fill(_ value: JSON) throws -> JSON {
            let text = value.dumps(JSONDumpOptions(ensureASCII: false))
                .replacingOccurrences(of: "{dir}", with: folder)
                .replacingOccurrences(of: "{today}", with: day.string(from: today))
                .replacingOccurrences(of: "{week_ago}", with: day.string(from: weekAgo))
            return try JSON.parse(text)
        }
        var found: [Scene] = []
        for scene in source["scenes"]?.arrayValue ?? [] {
            let filled = try fill(scene)
            guard let say = filled["say"]?.stringValue, !say.isEmpty else { continue }
            found.append(Scene(say: say.precomposedStringWithCanonicalMapping,
                               turns: filled["turns"]?.arrayValue ?? []))
        }
        guard !found.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        scenes = found
        folders = [folder] + (latestFolders ?? [NSHomeDirectory() + "/Downloads"])
    }

    public static func load(path: String, folder: String) throws -> DemoScript {
        try DemoScript(JSON.parse(Data(contentsOf: URL(fileURLWithPath: path))), folder: folder)
    }

    /// `{latest:heic,heif}`를 그 형식 중 가장 최근에 바뀐 파일의 경로로 바꾼다(아이폰에서 방금 받은 사진 같은 것).
    /// 허용 폴더와 `latestFolders`(기본 ~/Downloads)를 본다. 없으면 없는 경로로 두어 도구가 "파일 없음"을 알린다.
    func fillLatest(_ text: String) -> String {
        var result = text
        while let open = result.range(of: "{latest:"), let close = result[open.upperBound...].firstIndex(of: "}") {
            let extensions = result[open.upperBound..<close].split(separator: ",").map { $0.lowercased() }
            let found = latest(extensions: Set(extensions)) ?? folders.first.map { $0 + "/없는파일" } ?? "/없는파일"
            let escaped = found.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
            result.replaceSubrange(open.lowerBound...close, with: escaped)
        }
        return result
    }

    func latest(extensions: Set<String>) -> String? {
        var best: (path: String, date: Date)?
        for folder in folders {
            let urls = (try? FileManager.default.contentsOfDirectory(
                at: URL(fileURLWithPath: folder), includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles])) ?? []
            for url in urls where extensions.contains(url.pathExtension.lowercased()) {
                let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
                if best == nil || date > best!.date { best = (url.path, date) }
            }
        }
        return best?.path
    }

    /// 글 안에서 가장 뒤에 나오는 장면의 대사.
    func match(_ text: String) -> Scene? {
        let text = text.precomposedStringWithCanonicalMapping
        var best: (scene: Scene, at: String.Index)?
        for scene in scenes {
            guard let found = text.range(of: scene.say, options: .backwards) else { continue }
            if best == nil || found.lowerBound > best!.at { best = (scene, found.lowerBound) }
        }
        return best?.scene
    }
}

/// 대본대로 답하는 모델. 현재 요청은 대화에서 대본의 대사가 들어 있는 가장 마지막 사용자 글이고,
/// 몇 번째 답인지는 그 뒤에 쌓인 assistant 메시지 수로 정한다(요청을 다시 해도 처음부터 답한다).
public final class DemoModel: ModelClient, Sendable {
    let script: DemoScript
    let think: Duration
    /// `think`: 진짜 모델처럼 잠깐 생각한 뒤 답한다(첫 답은 이 시간, 이어지는 도구 호출은 1/3).
    public init(_ script: DemoScript, think: Duration = .seconds(1.8)) {
        self.script = script
        self.think = think
    }

    public func generate(
        _ messages: [JSON], _ tools: [ToolDefinition], allowTools: Bool, allowClarification: Bool
    ) async throws -> ModelTurn {
        for (index, message) in messages.enumerated().reversed() where message["role"]?.stringValue == "user" {
            guard let content = message["content"], !content.isNull,
                  let scene = script.match(content.stringValue ?? content.text) else { continue }
            let done = messages[(index + 1)...].filter { $0["role"]?.stringValue == "assistant" }.count
            try await Task.sleep(for: done == 0 ? think : think / 3)
            guard done < scene.turns.count else { return ModelTurn("시연 대본이 여기서 끝나요.", []) }
            let turn = scene.turns[done]
            let calls = (turn["calls"]?.arrayValue ?? []).enumerated().map { number, call in
                ToolCall("demo\(index)_\(done)_\(number)", call["name"]?.stringValue ?? "",
                         script.fillLatest((call["args"] ?? .null).dumps()))
            }
            return ModelTurn(turn["text"]?.stringValue, calls)
        }
        return ModelTurn("시연 대본에 없는 말이에요.", [])
    }
}

/// 녹음을 글로 바꾼 것처럼: 소리와 상관없이 대본의 대사를 차례로 돌려준다.
/// `~/.symbio-demo-cursor`에 번호(1부터)를 적어 두면 다음 한 번은 그 장면의 대사를 준다(다시 찍을 때).
public final class DemoVoice: @unchecked Sendable {  // `next` is behind `lock`
    let lines: [String]
    let cursorFile: String
    let delay: Duration
    private let lock = NSLock()
    private var next = 0

    public init(_ script: DemoScript, cursorFile: String = NSHomeDirectory() + "/.symbio-demo-cursor",
                delay: Duration = .seconds(1.2)) {
        lines = script.scenes.map(\.say)
        self.cursorFile = cursorFile
        self.delay = delay
    }

    public func transcribe(_ clip: URL, _ key: String) async throws -> String {
        try await Task.sleep(for: delay)  // 글로 바꾸는 시간처럼 보이게
        return lock.withLock {
            if let text = try? String(contentsOfFile: cursorFile, encoding: .utf8),
               let number = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)), number >= 1 {
                next = number - 1
                try? FileManager.default.removeItem(atPath: cursorFile)
            }
            let line = lines[next % lines.count]
            next += 1
            return line
        }
    }
}
