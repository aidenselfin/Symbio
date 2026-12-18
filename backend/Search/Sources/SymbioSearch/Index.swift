// File name candidates from the macOS Spotlight index, so a search need not walk every folder.
//
// The index only proposes paths. Each one is checked again like a file the walk found: it must
// lie below an allowed root, pass no link and no hidden or excluded folder, be a regular file and
// stay within the walk's depth. Anything the index cannot answer (off, missing, failed, too many
// hits, Linux) sends the search back to `walk()`, so a result is never worse than the full scan.

import Foundation
import SymbioCore

/// Source of file name candidates; the real one asks Spotlight, tests pass a fake.
public protocol FileIndex: Sendable {
    /// Per allowed root: paths whose name may contain one of `words` (a superset is fine, the
    /// caller checks). A root missing from the result is one the index cannot answer for.
    func nameCandidates(words: [String], roots: [String]) -> [String: [String]]
}

/// The index every search uses unless a caller hands another one (nil = always walk).
/// `SYMBIO_NO_SPOTLIGHT=1` turns the real index off.
public let defaultFileIndex: (any FileIndex)? = {
    #if os(macOS)
    ProcessInfo.processInfo.environment["SYMBIO_NO_SPOTLIGHT"] == "1" ? nil : SpotlightIndex()
    #else
    nil
    #endif
}()

/// Words to ask the index for: the longest word of each keyword. A name that holds the whole
/// keyword holds each of its words, so this finds at least every name the walk would.
/// nil when a keyword has no word long enough to narrow anything.
func indexWords(_ keywords: [String]) -> [String]? {
    var words: [String] = []
    for keyword in keywords {
        let longest = keyword.split(separator: " ").map(String.init).max { $0.unicodeScalars.count < $1.unicodeScalars.count }
        guard let word = longest, word.unicodeScalars.count >= 2 else { return nil }
        words.append(word)
    }
    return unique(words)
}

/// One candidate path as the walk would have seen it (nil = refuse it).
func verifiedEntry(_ path: String, root: String, _ limits: SearchLimits) -> Entry? {
    let clean = pyPath(path)
    guard clean != root, isRelative(clean, to: root) else { return nil }
    let relative = clean.split(separator: "/").dropFirst(root.split(separator: "/").count).map(String.init)
    guard let name = relative.last else { return nil }
    let folder = Array(relative.dropLast())
    // The same bounds the walk keeps: no hidden names, no excluded or too deep folders.
    if relative.contains(where: { $0.hasPrefix(".") || $0 == ".." }) { return nil }
    if folder.contains(where: { excludedDirs.contains($0) }) || folder.count > limits.maxDepth { return nil }
    guard let row = statRegular(root, folder, name) else { return nil }
    let rootName = root == "/" ? "" : String(root.split(separator: "/").last ?? "")
    return Entry(root: root, rootName: rootName, folder: folder, name: name, mtime: row.mtime, size: row.size)
}

/// Candidate files of `roots` the index could answer for, checked; plus the roots it could not.
func indexedEntries(_ index: any FileIndex, words: [String], roots: [String], _ limits: SearchLimits)
    -> (entries: [Entry], unanswered: [String])
{
    let answers = index.nameCandidates(words: words, roots: roots)
    var entries: [Entry] = []
    var unanswered: [String] = []
    var seen = Set<String>()
    for root in roots {
        guard let paths = answers[root] else { unanswered.append(root); continue }
        for path in paths {
            guard let entry = verifiedEntry(path, root: root, limits), seen.insert(entry.path).inserted else { continue }
            entries.append(entry)
        }
    }
    return (entries, unanswered)
}

// MARK: - Spotlight (mdfind)

/// Spotlight through the `mdfind` command: no shell, a time limit and a cap on the answer.
/// A root counts only when `mdutil` says its index is on and the index holds entries below it.
public final class SpotlightIndex: FileIndex, @unchecked Sendable {  // `status` is behind `lock`
    let mdfind: String
    let mdutil: String
    let seconds: Double
    let maxPaths: Int
    private let lock = NSLock()
    private var status: [String: (on: Bool, at: Date)] = [:]

    public init(mdfind: String = "/usr/bin/mdfind", mdutil: String = "/usr/bin/mdutil", seconds: Double = 3, maxPaths: Int = 5000) {
        self.mdfind = mdfind
        self.mdutil = mdutil
        self.seconds = seconds
        self.maxPaths = maxPaths
    }

    public func nameCandidates(words: [String], roots: [String]) -> [String: [String]] {
        guard !words.isEmpty, FileManager.default.isExecutableFile(atPath: mdfind) else { return [:] }
        var answers: [String: [String]] = [:]
        for root in roots where indexIsOn(root) {
            guard let output = run(mdfind, ["-0", "-onlyin", root, Self.query(words)]) else { continue }
            let paths = output.split(separator: 0, omittingEmptySubsequences: true).map { String(decoding: $0, as: UTF8.self) }
            if paths.count <= maxPaths { answers[root] = paths }  // too many hits: let the walk decide
        }
        return answers
    }

    /// Names that contain a word, in the composed and the decomposed form (Hangul names on disk
    /// are often decomposed); `c` ignores case, `d` accents.
    static func query(_ words: [String]) -> String {
        let escape = { (text: String) in text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") }
        // Swift treats the two forms as equal strings, so a Set of String would merge them.
        var seen = Set<[Unicode.Scalar]>()
        let forms = words.flatMap { [$0.precomposedStringWithCanonicalMapping, $0.decomposedStringWithCanonicalMapping] }
            .filter { seen.insert(Array($0.unicodeScalars)).inserted }
        return forms.map { "kMDItemFSName == \"*\(escape($0))*\"cd" }.joined(separator: " || ")
    }

    private func indexIsOn(_ root: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if let known = status[root], Date().timeIntervalSince(known.at) < 60 { return known.on }
        let text = run(mdutil, ["-s", root]).map { String(decoding: $0, as: UTF8.self) } ?? ""
        // `mdutil` speaks for the whole volume; a folder in Spotlight's privacy list has no entries.
        let on = text.contains("Indexing enabled") && indexedCount(root) > 0
        status[root] = (on, Date())
        return on
    }

    private func indexedCount(_ root: String) -> Int {
        guard let data = run(mdfind, ["-count", "-onlyin", root, "kMDItemFSName == \"*\""]) else { return 0 }
        return Int(String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    /// Standard output of the command, or nil when it did not start, failed or ran too long.
    private func run(_ path: String, _ arguments: [String]) -> Data? {
        guard FileManager.default.isExecutableFile(atPath: path) else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let pid = process.processIdentifier
        let over = Finished()
        let timer = DispatchWorkItem { over.killUnlessDone(pid) }
        DispatchQueue.global().asyncAfter(deadline: .now() + seconds, execute: timer)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        over.finish()
        timer.cancel()
        return process.terminationReason == .exit && process.terminationStatus == 0 ? data : nil
    }
}

/// Lets the time limit kill the command only while it has not ended (its pid may be reused after).
private final class Finished: @unchecked Sendable {  // `done` is behind `lock`
    private let lock = NSLock()
    private var done = false
    func finish() { lock.lock(); done = true; lock.unlock() }
    func killUnlessDone(_ pid: Int32) {
        lock.lock()
        if !done { kill(pid, SIGKILL) }
        lock.unlock()
    }
}
