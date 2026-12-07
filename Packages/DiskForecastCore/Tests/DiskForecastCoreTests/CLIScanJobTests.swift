@testable import DiskForecastCore
import Foundation
import Testing

struct CLIScanJobTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    @Test func onlyMovingCountsAreProgress() {
        var job = CLIScanJob(id: "a", automatic: false, startedAt: start)
        job.record(files: 10, bytes: 100, directories: 2, at: start.addingTimeInterval(5))
        #expect(job.lastProgressAt == start.addingTimeInterval(5))
        // The same counts later mean the scan is stuck on something, so the progress time stays.
        job.record(files: 10, bytes: 100, directories: 2, at: start.addingTimeInterval(60))
        #expect(job.lastProgressAt == start.addingTimeInterval(5))
        #expect(job.reported(now: start.addingTimeInterval(61)).elapsedSeconds == 61)
    }

    @Test func aFinishedJobStopsTheClock() {
        var job = CLIScanJob(id: "a", automatic: true, startedAt: start)
        job.enter(.listing, at: start.addingTimeInterval(30))
        #expect(job.isRunning)
        job.enter(.done, at: start.addingTimeInterval(40))
        #expect(!job.isRunning)
        #expect(job.finishedAt == start.addingTimeInterval(40))
        #expect(job.reported(now: start.addingTimeInterval(500)).elapsedSeconds == 40)
        // A finished job can't be cancelled or go back to measuring, and its counts stay put.
        job.enter(.cancelled, at: start.addingTimeInterval(50))
        job.record(files: 99, bytes: 99, directories: 9, at: start.addingTimeInterval(50))
        #expect(job.phase == .done)
        #expect(job.files == 0)
    }

    @Test func freshnessSaysHowOldTheMeasurementsAre() {
        let now = start.addingTimeInterval(100_000)
        #expect(CLIFreshness(measuredAt: nil, scanning: true, now: now).state == "none")
        let fresh = CLIFreshness(measuredAt: now.addingTimeInterval(-3_600), scanning: false, now: now)
        #expect(fresh.state == "fresh")
        #expect(fresh.ageSeconds == 3_600)
        #expect(CLIFreshness(measuredAt: now.addingTimeInterval(-12 * 3_600), scanning: false, now: now).state
            == "fresh")
        #expect(CLIFreshness(measuredAt: now.addingTimeInterval(-12 * 3_600 - 1), scanning: false, now: now).isStale)
    }

    @Test func aResponseFromAnOlderAppStillSaysWhetherItsScanning() {
        let status = CLIStatus(
            freeBytes: 1, capacityBytes: 2, purgeableBytes: 0, outlook: "steady", forecast: "", daysUntilFull: nil,
            bytesPerDay: nil, lowOnSpace: false, scanning: true, lastScan: nil, fullDiskAccess: true,
            safeToClearBytes: 0
        )
        #expect(CLIResponse(status: status).scanIsRunning)
        var done = CLIScanJob(id: "a", automatic: false, startedAt: start)
        done.enter(.done, at: start)
        // The job wins over the status flag, and an error never counts as running.
        #expect(!CLIResponse(status: status, scan: done).scanIsRunning)
        #expect(!CLIResponse(error: "no", status: status).scanIsRunning)
    }

    @Test func olderRepliesWithoutTheNewFieldsStillDecode() throws {
        let response = try CLIProtocol.decoder().decode(CLIResponse.self, from: Data(#"{"notes":[]}"#.utf8))
        #expect(response.scan == nil && response.freshness == nil && response.busy == nil)
        let request = try CLIProtocol.decoder().decode(CLIRequest.self, from: Data(#"{"action":"cancel-scan"}"#.utf8))
        #expect(request.action == .cancelScan)
    }

    @Test func waitsReportChangesAndThenOnAnInterval() {
        var job = CLIScanJob(id: "a", automatic: false, startedAt: start)
        let now = start.addingTimeInterval(10)
        #expect(ScanWait.shouldReport(job, after: nil, reportedAt: nil, now: now, interval: 2))
        #expect(!ScanWait.shouldReport(job, after: job, reportedAt: now, now: now.addingTimeInterval(1), interval: 2))
        #expect(ScanWait.shouldReport(job, after: job, reportedAt: now, now: now.addingTimeInterval(2), interval: 2))
        var listing = job
        listing.enter(.listing, at: now)
        #expect(ScanWait.shouldReport(listing, after: job, reportedAt: now, now: now, interval: 2))
        job.id = "b"
        #expect(ScanWait.shouldReport(job, after: listing, reportedAt: now, now: now, interval: 2))
    }

    @Test func followingAJobSaysWhenItWasReplaced() {
        var job = CLIScanJob(id: "b", automatic: false, startedAt: start)
        #expect(ScanWait.note(following: "b", found: job) == nil)
        #expect(ScanWait.note(following: "a", found: job)?.contains("replaced by scan b") == true)
        job.enter(.done, at: start)
        #expect(ScanWait.note(following: "a", found: job)?.contains("followed by scan b") == true)
        #expect(ScanWait.note(following: "a", found: nil)?.contains("no record") == true)
    }

    @Test func readsWaits() {
        #expect(ScanWait.seconds("90") == 90)
        #expect(ScanWait.seconds("90s") == 90)
        #expect(ScanWait.seconds("5m") == 300)
        #expect(ScanWait.seconds("1.5H") == 5_400)
        #expect(ScanWait.seconds("0") == 0)
        #expect(ScanWait.seconds("-1") == nil)
        #expect(ScanWait.seconds("m") == nil)
        #expect(ScanWait.seconds("25h") == nil)
    }
}

struct CleanupRefreshTests {
    private let home = "/Users/me"

    private var items: [CleanupItem] {
        [
            CleanupItem(
                id: "logs", title: "Logs", explanation: "", group: .safeToClear, action: .trash, entries: [
                    CleanupEntry(path: "/Users/me/Library/Logs/a", bytes: 100),
                    CleanupEntry(path: "/Users/me/Library/Logs/b", bytes: 200)
                ]
            ),
            CleanupItem(
                id: "pnpm-store", title: "pnpm store", explanation: "", group: .worthALook,
                action: .useTool("pnpm"), entries: [CleanupEntry(path: "/Users/me/Library/pnpm/store", bytes: 900)]
            )
        ]
    }

    @Test func namesItemsAndPathsOnTheListOnly() throws {
        #expect(try CleanupRefresh.entries(for: ["logs"], in: items, home: home).count == 2)
        // Measuring changes nothing, so tool-managed items can be named too, unlike with trash.
        #expect(try CleanupRefresh.entries(for: ["pnpm-store"], in: items, home: home).count == 1)
        let byPath = try CleanupRefresh.entries(for: ["~/Library/Logs/b/", "logs"], in: items, home: home)
        #expect(byPath.map(\.path) == ["/Users/me/Library/Logs/b", "/Users/me/Library/Logs/a"])
        #expect(throws: CLIUsageError.self) {
            try CleanupRefresh.entries(for: ["/Users/me/Documents"], in: items, home: home)
        }
    }

    @Test func updatesMeasuredEntriesAndDropsWhatsGone() {
        let measured: Set = ["/Users/me/Library/Logs/a", "/Users/me/Library/Logs/b", "/Users/me/Library/pnpm/store"]
        let sizes = ["/Users/me/Library/Logs/a": 5, "/Users/me/Library/pnpm/store": Int64(0)]
        let updated = CleanupRefresh.applying(sizes, measured: measured, to: items)
        #expect(updated.map(\.id) == ["logs", "pnpm-store"])
        #expect(updated[0].entries.map(\.bytes) == [5])
        #expect(updated[1].bytes == 0)
        // An item whose every entry is gone comes off the list; unmeasured entries keep their sizes.
        let gone = CleanupRefresh.applying([:], measured: ["/Users/me/Library/pnpm/store"], to: items)
        #expect(gone.map(\.id) == ["logs"])
        #expect(gone[0].bytes == 300)
    }

    @Test func measuresFoldersAndCompanionsOnDisk() throws {
        let folder = TestFolders.make("refresh")
        let inner = folder.appending(path: "inner")
        try FileManager.default.createDirectory(at: inner, withIntermediateDirectories: true)
        try Data(count: 64_000).write(to: inner.appending(path: "big"))
        let companion = TestFolders.make("companion")
        try Data(count: 8_000).write(to: companion)
        let missing = TestFolders.make("missing").path
        let entries = [
            CleanupEntry(path: folder.path, bytes: 1, companions: [companion.path]),
            CleanupEntry(path: missing, bytes: 1)
        ]
        let sizes = CleanupRefresh.measure(entries)
        let folderBytes = try #require(CleanupRefresh.allocatedSize(of: folder.path))
        let companionBytes = try #require(CleanupRefresh.allocatedSize(of: companion.path))
        #expect(folderBytes >= 64_000)
        #expect(companionBytes >= 8_000)
        #expect(sizes[folder.path] == folderBytes + companionBytes)
        #expect(sizes[missing] == nil)
    }
}
