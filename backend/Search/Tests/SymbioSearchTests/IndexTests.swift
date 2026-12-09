import Foundation
import SymbioCore
import Testing
@testable import SymbioSearch

// The Spotlight index only proposes candidates; these tests use a fake index (the real one needs
// macOS) and fake `mdfind`/`mdutil` scripts for the command wrapper.

final class FakeIndex: FileIndex, @unchecked Sendable {
    let answers: [String: [String]]
    private let lock = NSLock()
    private var asked: [[String]] = []
    init(_ answers: [String: [String]]) { self.answers = answers }
    var calls: [[String]] { lock.lock(); defer { lock.unlock() }; return asked }
    func nameCandidates(words: [String], roots: [String]) -> [String: [String]] {
        lock.lock(); asked.append(words); lock.unlock()
        return answers
    }
}

func findWith(
    _ index: (any FileIndex)?, _ roots: [URL], _ keywords: [String], _ extra: [(String, JSON)] = [],
    limits: SearchLimits = SearchLimits()
) -> JSON {
    try! findFiles(
        .object([("keywords", strings(keywords))] + extra), roots: roots, limits: limits, index: index
    ).structured!
}

@Suite struct IndexSearchTests {
    @Test func indexedNameMatchSkipsTheWalk() {
        let t = Tmp()
        write(t.at("a/회의록.md"), "x")
        write(t.at("b/회의록_초안.md"), "x")  // not in the index: proves nothing walked the tree
        let index = FakeIndex([t.path: [t.at("a/회의록.md").path]])
        let response = findWith(index, [t.url], ["회의록"])
        #expect(response["stage"] == "name" && response["decision"] == "single")
        #expect(names(response) == ["회의록.md"])
        #expect(index.calls == [["회의록"]])
    }

    @Test func indexedAndWalkedResultsAgree() {
        let t = Tmp()
        for path in ["a/report 1.txt", "a/b/Report_2.txt", "c/other.txt", "report.md"] { write(t.at(path), "x") }
        let walked = findWith(nil, [t.url], ["report"])
        let all = ["a/report 1.txt", "a/b/Report_2.txt", "report.md"].map { t.at($0).path }
        let indexed = findWith(FakeIndex([t.path: all]), [t.url], ["report"])
        #expect(indexed == walked)
    }

    @Test func noIndexAnswerFallsBackToTheWalk() {
        let t = Tmp()
        write(t.at("notes/회의록.md"), "x")
        for answers in [[:], [t.path: []], ["/elsewhere": ["/elsewhere/회의록.md"]]] as [[String: [String]]] {
            let response = findWith(FakeIndex(answers), [t.url], ["회의록"])
            #expect(response["stage"] == "name" && names(response) == ["회의록.md"])
        }
    }

    @Test func indexMissWithOnlyPathOrContentHitsStillSearchesThosePlaces() {
        let t = Tmp()
        write(t.at("회의록/a.txt"), "x")
        write(t.at("b.txt"), "회의록 내용")
        let index = FakeIndex([t.path: []])
        #expect(findWith(index, [t.url], ["회의록"])["stage"] == "path")
        try! FileManager.default.removeItem(at: t.at("회의록"))
        #expect(findWith(index, [t.url], ["회의록"])["stage"] == "content")
    }

    @Test func unanswerableRootIsWalkedAndTheOtherOneIsIndexed() {
        let a = Tmp(), b = Tmp()
        write(a.at("plan.txt"), "x")
        write(a.at("plan_unindexed.txt"), "x")
        write(b.at("plan_b.txt"), "x")
        let index = FakeIndex([a.path: [a.at("plan.txt").path]])  // b has no answer
        let response = findWith(index, [a.url, b.url], ["plan"])
        #expect(Set(names(response)) == ["plan.txt", "plan_b.txt"])
    }

    @Test func candidatesGoThroughTheSameChecksAsWalkedFiles() {
        let t = Tmp(), outside = Tmp()
        write(t.at("ok/plan.txt"), "x")
        write(t.at(".hidden/plan.txt"), "x")
        write(t.at("node_modules/plan.txt"), "x")
        write(t.at("d1/d2/d3/plan_deep.txt"), "x")
        write(outside.at("plan_out.txt"), "x")
        write(outside.at("real/plan_linked.txt"), "x")
        link(t.at("plan_link.txt"), to: outside.at("plan_out.txt"))
        link(t.at("linkdir"), to: outside.at("real"))
        mkdirs(t.at("plan_dir"))
        var limits = SearchLimits()
        limits.maxDepth = 2
        let proposed = [
            "ok/plan.txt", ".hidden/plan.txt", "node_modules/plan.txt", "d1/d2/d3/plan_deep.txt", "plan_link.txt",
            "linkdir/plan_linked.txt", "plan_dir", "missing/plan.txt", "../x/plan.txt", "ok/../plan_up.txt",
        ].map { t.at($0).path } + [outside.at("plan_out.txt").path, t.path, "relative/plan.txt"]
        let response = findWith(FakeIndex([t.path: proposed]), [t.url], ["plan"], limits: limits)
        #expect(response["stage"] == "name" && names(response) == ["plan.txt"])
        #expect(!(response["candidates"]?.arrayValue ?? []).contains { $0["path"]?.stringValue?.contains("outside") ?? false })
    }

    @Test func nothingVerifiedMeansTheWalkRuns() {
        let t = Tmp()
        write(t.at("plan.txt"), "x")
        let index = FakeIndex([t.path: [t.at("gone/plan.txt").path]])  // stale entry
        #expect(names(findWith(index, [t.url], ["plan"])) == ["plan.txt"])
    }

    @Test func conditionsApplyToIndexedFilesAndFallBackWhenNoneRemain() {
        let t = Tmp()
        write(t.at("plan.txt"), "x")
        write(t.at("plan.md"), "x")
        let index = FakeIndex([t.path: [t.at("plan.txt").path]])
        #expect(names(findWith(index, [t.url], ["plan"], [("extensions", strings(["txt"]))])) == ["plan.txt"])
        // The only indexed file is filtered out, so the walk finds plan.md.
        #expect(names(findWith(index, [t.url], ["plan"], [("extensions", strings(["md"]))])) == ["plan.md"])
        #expect(throws: ToolError.self) {
            _ = try findFiles(
                .object([("keywords", strings(["plan"])), ("modified_after", .string("2026-13-45"))]),
                roots: [t.url], index: index
            )
        }
    }

    @Test func aKeywordWithNoLongWordNeverAsksTheIndex() {
        let t = Tmp()
        write(t.at("a.txt"), "x")
        let index = FakeIndex([t.path: [t.at("a.txt").path]])
        #expect(names(findWith(index, [t.url], ["a"])) == ["a.txt"])
        #expect(index.calls.isEmpty)
        #expect(indexWords(["meeting notes", "회의"]) == ["meeting", "회의"])
        #expect(indexWords(["x", "ok"]) == nil)
    }

    @Test func rootsKeepTheirOrderAndDuplicatesCollapse() {
        let t = Tmp()
        write(t.at("plan.txt"), "x")
        let path = t.at("plan.txt").path
        let response = findWith(FakeIndex([t.path: [path, path]]), [t.url], ["plan"])
        #expect(response["decision"] == "single")
    }
}

@Suite struct SpotlightCommandTests {
    /// A folder with stand-ins for `mdutil` and `mdfind`.
    func tools(mdutil: String = "echo '/: Indexing enabled.'", mdfind: String) -> (Tmp, SpotlightIndex) {
        let t = Tmp()
        for (name, body) in [("mdutil", mdutil), ("mdfind", mdfind)] {
            let counted = name == "mdfind" ? "[ \"$1\" = -count ] && { echo 5; exit 0; }\n" : ""
            write(t.at(name), "#!/bin/sh\n\(counted)\(body)\n")
            chmod(t.at(name).path, 0o755)
        }
        return (t, SpotlightIndex(mdfind: t.at("mdfind").path, mdutil: t.at("mdutil").path, seconds: 1, maxPaths: 3))
    }

    @Test func readsNulSeparatedPaths() {
        let (dir, index) = tools(mdfind: #"printf '/r/a b.txt\0/r/한글.md\0'"#)
        #expect(index.nameCandidates(words: ["a"], roots: ["/r"]) == ["/r": ["/r/a b.txt", "/r/한글.md"]])
        withExtendedLifetime(dir) {}
    }

    @Test func offFailedSlowOrOversizedAnswersAreNoAnswer() {
        let (d1, off) = tools(mdutil: "echo '/: Indexing disabled.'", mdfind: "printf '/r/a\\0'")
        #expect(off.nameCandidates(words: ["a"], roots: ["/r"]).isEmpty)
        let (d2, failed) = tools(mdfind: "exit 3")
        #expect(failed.nameCandidates(words: ["a"], roots: ["/r"]).isEmpty)
        let (d3, slow) = tools(mdfind: "exec sleep 30")
        let started = Date()
        #expect(slow.nameCandidates(words: ["a"], roots: ["/r"]).isEmpty)
        #expect(Date().timeIntervalSince(started) < 10)
        let (d4, many) = tools(mdfind: "printf '/r/1\\0/r/2\\0/r/3\\0/r/4\\0'")
        #expect(many.nameCandidates(words: ["a"], roots: ["/r"]).isEmpty)
        let missing = SpotlightIndex(mdfind: "/nonexistent/mdfind", mdutil: "/nonexistent/mdutil")
        #expect(missing.nameCandidates(words: ["a"], roots: ["/r"]).isEmpty)
        withExtendedLifetime([d1, d2, d3, d4]) {}
    }

    @Test func aRootWithNothingIndexedBelowItIsNoAnswer() {
        let t = Tmp()
        for (name, body) in [("mdutil", "echo 'Indexing enabled.'"), ("mdfind", "[ \"$1\" = -count ] && echo 0 || printf '/r/a\\0'")] {
            write(t.at(name), "#!/bin/sh\n\(body)\n")
            chmod(t.at(name).path, 0o755)
        }
        let index = SpotlightIndex(mdfind: t.at("mdfind").path, mdutil: t.at("mdutil").path)
        #expect(index.nameCandidates(words: ["a"], roots: ["/r"]).isEmpty)
    }

    @Test func eachRootIsAskedAloneWithAnEscapedQuery() {
        let t = Tmp()
        let log = t.at("log").path
        let (dir, index) = tools(mdfind: "echo \"$@\" >> '\(log)'")
        _ = index.nameCandidates(words: [#"a"b\c"#], roots: ["/r1", "/r2"])
        let lines = (try? String(contentsOfFile: log, encoding: .utf8))?.split(separator: "\n").map(String.init) ?? []
        #expect(lines.count == 2 && lines[0].hasPrefix("-0 -onlyin /r1 ") && lines[1].hasPrefix("-0 -onlyin /r2 "))
        withExtendedLifetime(dir) {}
        #expect(SpotlightIndex.query([#"a"b\c"#]) == #"kMDItemFSName == "*a\"b\\c*"cd"#)
    }

    @Test func queryAsksForComposedAndDecomposedForms() {
        let nfc = "한글".precomposedStringWithCanonicalMapping, nfd = "한글".decomposedStringWithCanonicalMapping
        #expect(SpotlightIndex.query(["한글"]) == "kMDItemFSName == \"*\(nfc)*\"cd || kMDItemFSName == \"*\(nfd)*\"cd")
    }

    @Test func realIndexIsUsedEndToEndThroughTheCommand() {
        let t = Tmp(), bin = Tmp()
        write(t.at("plan.txt"), "x")
        write(t.at("plan_unindexed.txt"), "x")
        for (name, body) in [("mdutil", "echo 'Indexing enabled.'"), ("mdfind", "printf '\(t.at("plan.txt").path)\\0'")] {
            let counted = name == "mdfind" ? "[ \"$1\" = -count ] && { echo 5; exit 0; }\n" : ""
            write(bin.at(name), "#!/bin/sh\n\(counted)\(body)\n")
            chmod(bin.at(name).path, 0o755)
        }
        let index = SpotlightIndex(mdfind: bin.at("mdfind").path, mdutil: bin.at("mdutil").path)
        #expect(names(findWith(index, [t.url], ["plan"])) == ["plan.txt"])
    }
}
