@testable import DiskForecastCore
import Foundation
import Testing

struct CleanupReportTests {
    let home = "/Users/test"
    let scanned = Date(timeIntervalSince1970: 1_796_000_000)

    var items: [CleanupItem] {
        [
            CleanupItem(
                id: "stale-builds", title: "Build folders", explanation: "", group: .safeToClear, action: .trash,
                entries: [
                    CleanupEntry(path: home + "/code/app/node_modules", bytes: 300),
                    CleanupEntry(path: home + "/code/application/target", bytes: 500),
                    CleanupEntry(path: home + "/code/other/node_modules", bytes: 300)
                ]
            ),
            CleanupItem(
                id: "docker", title: "Docker", explanation: "", group: .safeToClear, action: .useTool("docker"),
                entries: [CleanupEntry(path: home + "/Library/Containers/com.docker.docker", bytes: 900)]
            ),
            CleanupItem(
                id: "downloads", title: "Big downloads", explanation: "", group: .worthALook, action: .trash,
                entries: [CleanupEntry(path: home + "/Downloads/big.dmg", bytes: 100)]
            )
        ]
    }

    private func report(
        _ query: CLICleanupQuery, items: [CleanupItem]? = nil, now: Date? = nil,
        inUse: @escaping (CleanupEntry) -> String? = { _ in nil }
    ) throws -> CLICleanupReport {
        try CLICleanupReport(
            items: items ?? self.items, query: query, home: home, scannedAt: scanned, scanning: false,
            now: now ?? scanned.addingTimeInterval(60), inUse: inUse
        )
    }

    @Test func summaryKeepsTotalsAndListsNoPaths() throws {
        let summary = try report(CLICleanupQuery(summaryOnly: true))
        #expect(summary.candidates == nil)
        #expect(summary.total == CLICleanupTotals(items: 3, candidates: 5, bytes: 2_100))
        #expect(summary.matched == summary.total)
        #expect(summary.omitted == 5)
        #expect(summary.groups.map(\.bytes) == [2_000, 100])
        #expect(summary.items.map(\.id) == ["stale-builds", "docker", "downloads"])
        #expect(summary.items[1].tool == "docker")
        #expect(summary.nextAction == nil && !summary.stale)
    }

    @Test func pathPrefixMatchesWholeFoldersOnly() throws {
        // ~/code/app must not match ~/code/application.
        let scoped = try report(CLICleanupQuery(pathPrefix: "~/code/app/"))
        #expect(scoped.candidates?.map(\.path) == [home + "/code/app/node_modules"])
        #expect(scoped.matched.bytes == 300)
        #expect(scoped.total.bytes == 2_100)
        #expect(scoped.omitted == 0 && scoped.nextCursor == nil)
    }

    @Test func filtersByGroupItemSizeAndEligibility() throws {
        let worth = try report(CLICleanupQuery(groups: ["worth-a-look"]))
        #expect(worth.candidates?.map(\.item) == ["downloads"])
        let big = try report(CLICleanupQuery(items: ["stale-builds", "docker"], minBytes: 500))
        #expect(big.candidates?.map(\.bytes) == [900, 500])
        let busy = home + "/code/other/node_modules"
        let eligible = try report(CLICleanupQuery(eligibleOnly: true)) { $0.path == busy ? "Xcode" : nil }
        #expect(eligible.candidates?.map(\.path) == [
            home + "/code/application/target", home + "/code/app/node_modules", home + "/Downloads/big.dmg"
        ])
        let all = try report(CLICleanupQuery()) { $0.path == busy ? "Xcode" : nil }
        let blocked = all.candidates?.filter { !$0.eligible }.map(\.item)
        #expect(blocked == ["docker", "stale-builds"])
        #expect(throws: CLIUsageError.self) { try report(CLICleanupQuery(groups: ["everything"])) }
    }

    @Test func pagesInAStableOrderAndNamesWhatsLeft() throws {
        let first = try report(CLICleanupQuery(limit: 2))
        // Largest first; equal sizes by path.
        #expect(first.candidates?.map(\.bytes) == [900, 500])
        #expect(first.omitted == 3)
        let cursor = try #require(first.nextCursor)
        let second = try report(CLICleanupQuery(limit: 2, cursor: cursor))
        #expect(second.candidates?.map(\.path) == [home + "/code/app/node_modules", home + "/code/other/node_modules"])
        let next = try #require(second.nextCursor)
        let third = try report(CLICleanupQuery(limit: 2, cursor: next))
        #expect(third.candidates?.map(\.path) == [home + "/Downloads/big.dmg"])
        #expect(third.nextCursor == nil && third.omitted == 4)
        #expect(try report(CLICleanupQuery(limit: 2)) == first)
    }

    @Test func aCursorFromAnotherSnapshotIsRefused() throws {
        let cursor = try #require(try report(CLICleanupQuery(limit: 1)).nextCursor)
        var changed = items
        changed.removeLast()
        #expect(throws: CLIUsageError.self) { try report(CLICleanupQuery(cursor: cursor), items: changed) }
        #expect(throws: CLIUsageError.self) { try report(CLICleanupQuery(cursor: "nonsense")) }
    }

    @Test func fetchesCandidatesByAnIDThatOutlastsTheScan() throws {
        let path = home + "/code/app/node_modules"
        let id = CLICleanupReport.candidateID(item: "stale-builds", path: path)
        #expect(id.hasPrefix("stale-builds:") && id.count == "stale-builds:".count + 12)
        // A later scan with a different size and order gives the same ID.
        let later = [CleanupItem(
            id: "stale-builds", title: "", explanation: "", group: .safeToClear, action: .trash,
            entries: [CleanupEntry(path: home + "/x", bytes: 1), CleanupEntry(path: path, bytes: 999)]
        )]
        let fetched = try report(CLICleanupQuery(candidates: [id, "stale-builds:gone"]), items: later)
        #expect(fetched.candidates?.map(\.path) == [path])
        #expect(fetched.missing == ["stale-builds:gone"])
        #expect(fetched.snapshot != (try report(CLICleanupQuery(candidates: [id]))).snapshot)
    }

    @Test func saysWhenTheListIsStale() throws {
        let old = try report(CLICleanupQuery(summaryOnly: true), now: scanned.addingTimeInterval(13 * 3_600))
        #expect(old.stale)
        #expect(old.ageSeconds == 13 * 3_600)
        #expect(old.nextAction?.command == "diskforecast scan --wait")
    }
}
