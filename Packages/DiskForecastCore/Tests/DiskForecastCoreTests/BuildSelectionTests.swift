@testable import DiskForecastCore
import Foundation
import Testing

struct BuildSelectionTests {
    let fixture: GitFixture
    var home: String { fixture.base.path }
    var next: String { fixture.main + "/apps/web/.next" }

    init() throws {
        fixture = try GitFixture()
        try write(fixture.main + "/.gitignore", ".next\n")
        try write(fixture.main + "/apps/web/package.json", "{}")
        try write(fixture.main + "/apps/web/src/page.tsx")
        try write(next + "/server/app/page.js", bytes: 16_384)
        try write(next + "/server/chunks/1.js", bytes: 16_384)
        try write(next + "/dev/server/app/page.js", bytes: 4_096)
        try write(next + "/dev/trace", bytes: 4_096)
    }

    private func write(_ path: String, _ text: String = "x", bytes: Int? = nil) throws {
        let url = URL(filePath: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try (bytes.map { Data(count: $0) } ?? Data(text.utf8)).write(to: url)
    }

    private var items: [CleanupItem] {
        [
            CleanupItem(
                id: "build-folders", title: "Build folders", explanation: "", group: .safeToClear, action: .trash,
                entries: [CleanupEntry(path: next, bytes: 2_400, rebuildable: .nextBuild)]
            ),
            CleanupItem(
                id: "downloads", title: "Big downloads", explanation: "", group: .worthALook, action: .trash,
                entries: [CleanupEntry(path: home + "/Downloads", bytes: 10)]
            )
        ]
    }

    private func select(_ target: String) throws(CLIUsageError) -> BuildSelection? {
        try BuildSelection.select(target, in: items, home: home)
    }

    @Test func picksTheInactiveServerBuildAndLeavesTheLiveDevBuild() throws {
        let selection = try #require(try select(next + "/server/"))
        #expect(selection.path == next + "/server")
        #expect(selection.root.path == next)
        #expect(selection.entry.name == ".next/server")
        #expect(selection.bytes >= 32_768)
        let picked = CLISelection(selection)
        #expect(picked.bytes == selection.bytes && picked.withinBytes == 2_400 && picked.within == next)

        // A dev server has a file open in .next/dev, so the whole .next is busy but .next/server isn't.
        let trace = Trasher.resolved(next + "/dev/trace")
        let openFiles = OpenFiles(processes: [(name: "next-server", paths: [trace])])
        let whole = ActiveUse.check([items[0].entries[0]], openFiles: openFiles, home: home)
        #expect(whole.blocked.map(\.path) == [next])
        let part = ActiveUse.check([selection.entry], openFiles: openFiles, home: home)
        #expect(part.eligible.map(\.path) == [next + "/server"])
        #expect(part.blocked.isEmpty)

        #expect(selection.isUnchanged())
        let report = TestFolders.trasher(home: home).trash([selection.entry], openFiles: openFiles)
        #expect(report.moved == [next + "/server"])
        #expect(FileManager.default.fileExists(atPath: next + "/dev/trace"))
    }

    @Test func leavesWholeEntriesAndOtherPathsToTheList() throws {
        #expect(try select(next) == nil)
        #expect(try select("build-folders") == nil)
        // Not inside a build folder: matched against the list as before, which refuses it.
        #expect(try select(fixture.main + "/apps/web/src/page.tsx") == nil)
        #expect(try select(home + "/Downloads/thing") == nil)
        #expect(try select(fixture.main + "/apps/web/src/../.next/server") == nil)
    }

    @Test func refusesTraversalAndLinks() throws {
        #expect(throws: CLIUsageError.self) { try select(next + "/../src/page.tsx") }
        #expect(throws: CLIUsageError.self) { try select(next + "/server/../../package.json") }
        #expect(throws: CLIUsageError.self) { try select(next + "/./server") }
        #expect(throws: CLIUsageError.self) { try select(next + "/missing") }
        let source = fixture.main + "/apps/web/src"
        try FileManager.default.createSymbolicLink(atPath: next + "/escape", withDestinationPath: source)
        #expect(throws: CLIUsageError.self) { try select(next + "/escape") }
        #expect(throws: CLIUsageError.self) { try select(next + "/escape/page.tsx") }
    }

    @Test func refusesSourceConfigAndTrackedFiles() throws {
        try write(next + "/server/page.tsx")
        try write(next + "/next.config.mjs")
        try write(next + "/.env.local")
        #expect(throws: CLIUsageError.self) { try select(next + "/server/page.tsx") }
        #expect(throws: CLIUsageError.self) { try select(next + "/next.config.mjs") }
        #expect(throws: CLIUsageError.self) { try select(next + "/.env.local") }
        #expect(try select(next + "/server/chunks/1.js") != nil)

        try fixture.git(["add", "-f", "apps/web/.next/server/app/page.js"], in: fixture.main)
        let error = #expect(throws: CLIUsageError.self) { try select(next + "/server") }
        #expect(error?.message.contains("git tracks") == true)
        // Even an untouched part of a folder git tracks files in stays.
        #expect(throws: CLIUsageError.self) { try select(next + "/dev") }
    }

    @Test func refusesPartsOfAFolderNotListedAsRebuildable() throws {
        let held = [CleanupItem(
            id: "held", title: "Held", explanation: "", group: .worthALook, action: .trash,
            entries: [CleanupEntry(path: next, bytes: 2_400)]
        )]
        #expect(try BuildSelection.select(next + "/server", in: held, home: home) == nil)
    }

    @Test func noticesWhenThePickedFolderIsSwapped() throws {
        let selection = try #require(try select(next + "/server"))
        try FileManager.default.moveItem(atPath: next + "/server", toPath: next + "/server-old")
        try FileManager.default.createSymbolicLink(atPath: next + "/server", withDestinationPath: fixture.main)
        #expect(!selection.isUnchanged())
    }
}
