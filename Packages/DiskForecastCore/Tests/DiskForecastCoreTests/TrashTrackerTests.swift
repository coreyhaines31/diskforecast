@testable import DiskForecastCore
import Foundation
import Testing

struct TrashTrackerTests {
    let trash: String
    private let start = Date(timeIntervalSince1970: 1_796_000_000)

    init() throws {
        let base = TestFolders.make("DiskForecastTrashTracker")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        trash = Trasher.resolved(base.path)
    }

    private func write(_ name: String, bytes: Int) throws {
        let url = URL(filePath: trash + "/" + name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(count: bytes).write(to: url)
    }

    private func measured(_ outcome: TrashTracker.Outcome) -> Int64? {
        if case .bytes(let bytes) = outcome { return bytes }
        return nil
    }

    @Test func measuresWhatOthersMoveInAndOut() async throws {
        let empty = try #require(measured(await TrashTracker.measure(trash)))
        #expect(empty == 0)
        // Finder or the trash command moves a folder in.
        try write("recordings/a.mov", bytes: 300_000)
        let added = try #require(measured(await TrashTracker.measure(trash)))
        #expect(added >= 300_000)
        // Then something takes it out again, like Put Back.
        try FileManager.default.removeItem(atPath: trash + "/recordings")
        #expect(measured(await TrashTracker.measure(trash)) == 0)
    }

    @Test func noticesAFolderMovedInByAnotherApp() async throws {
        let (changes, notice) = AsyncStream<Void>.makeStream()
        let watcher = try #require(TrashWatcher(folder: trash) { notice.yield() })
        defer { _ = watcher }
        try FileManager.default.createDirectory(atPath: trash + "/archive", withIntermediateDirectories: false)
        var iterator = changes.makeAsyncIterator()
        #expect(await iterator.next() != nil)
    }

    @Test func aZeroIsOnlyEmptyUntilTheTrashChanges() {
        var tracker = TrashTracker()
        #expect(!tracker.isConfirmedEmpty)
        #expect(tracker.state == .notMeasured)
        _ = tracker.begin(at: start)
        tracker.finish(.bytes(0), at: start)
        #expect(tracker.isConfirmedEmpty)
        tracker.noteChange(at: start.addingTimeInterval(5))
        #expect(tracker.state == .changed)
        #expect(!tracker.isConfirmedEmpty)
        #expect(!tracker.isCurrent)
        let reported = CLITrashMeasurement(tracker, now: start.addingTimeInterval(6))
        #expect(reported.state == "changed")
        #expect(reported.lastMeasuredBytes == 0)
        #expect(reported.ageSeconds == 6)
    }

    @Test func anUnreadableTrashIsNeverAZero() async throws {
        try write("locked/a.bin", bytes: 100)
        chmod(trash + "/locked", 0)
        defer { chmod(trash + "/locked", 0o755) }
        let partly = await TrashTracker.measure(trash)
        guard case .unreadable = partly else {
            Issue.record("Expected unreadable, got \(partly)")
            return
        }
        #expect(await TrashTracker.measure(trash + "/missing") != .bytes(0))

        var tracker = TrashTracker()
        _ = tracker.begin(at: start)
        tracker.finish(.bytes(0), at: start)
        _ = tracker.begin(at: start)
        tracker.finish(partly, at: start)
        #expect(tracker.state == .unreadable)
        #expect(tracker.bytes == nil)
        #expect(!tracker.isConfirmedEmpty)
        #expect(tracker.needsMeasuring(now: start, freshFor: 10))
        #expect(CLITrashMeasurement(tracker).reason != nil)
    }

    @Test func waitsOutALargeMoveAndMeasuresOnce() {
        var tracker = TrashTracker()
        _ = tracker.begin(at: start)
        tracker.finish(.bytes(0), at: start)
        // A move that touches the Trash every half second for 20 seconds.
        for tick in 0..<40 {
            let now = start.addingTimeInterval(10 + Double(tick) / 2)
            tracker.noteChange(at: now)
            #expect(tracker.dueAt == now.addingTimeInterval(TrashTracker.quiet))
        }
        // One measurement starts once it's quiet; another can't start beside it.
        let due = start.addingTimeInterval(29.5 + TrashTracker.quiet)
        let first = tracker.begin(at: due)
        let second = tracker.begin(at: due)
        #expect(first && !second)
        #expect(tracker.dueAt == nil)
        // A change during the measurement may be missing from it, so it's measured again after.
        tracker.noteChange(at: due.addingTimeInterval(1))
        tracker.finish(.bytes(38_500_000_000), at: due.addingTimeInterval(3))
        #expect(tracker.state == .changed)
        #expect(tracker.dueAt == due.addingTimeInterval(1 + TrashTracker.quiet))
        // Without one, it's settled.
        let again = tracker.begin(at: due.addingTimeInterval(4))
        #expect(again)
        tracker.finish(.bytes(38_500_000_000), at: due.addingTimeInterval(6))
        #expect(tracker.state == .measured)
        #expect(tracker.dueAt == nil)
    }

    @Test func measuresAtLeastEveryMinuteWhileChangesKeepComing() {
        var tracker = TrashTracker()
        for second in 0..<120 { tracker.noteChange(at: start.addingTimeInterval(Double(second))) }
        #expect(tracker.dueAt == start.addingTimeInterval(TrashTracker.longestWait))
    }

    @Test func measuresWhenLookedAtOnlyWhenOutOfDate() {
        var tracker = TrashTracker()
        #expect(tracker.needsMeasuring(now: start, freshFor: 10))
        _ = tracker.begin(at: start)
        tracker.finish(.bytes(5), at: start)
        #expect(!tracker.needsMeasuring(now: start.addingTimeInterval(5), freshFor: 10))
        #expect(tracker.needsMeasuring(now: start.addingTimeInterval(11), freshFor: 10))
        tracker.noteChange(at: start.addingTimeInterval(1))
        #expect(tracker.needsMeasuring(now: start.addingTimeInterval(2), freshFor: 10))
    }
}

struct TrashBinEmptyTests {
    let home: String

    init() throws {
        let base = TestFolders.make("DiskForecastEmpty")
        try FileManager.default.createDirectory(at: base.appending(path: ".Trash"), withIntermediateDirectories: true)
        home = Trasher.resolved(base.path)
    }

    private func write(_ name: String) throws {
        try Data(count: 10).write(to: URL(filePath: home + "/.Trash/" + name))
    }

    @Test func emptiesOnlyWhatWasConfirmed() throws {
        let bin = TrashBin(home: home)
        try write("old.log")
        try write("swapped.log")
        try write("put-back.log")
        let confirmed = try bin.snapshot()
        // After the confirmation: Finder moves something new in, something is put back, and another
        // file takes a confirmed name.
        try write("arrived.log")
        try FileManager.default.removeItem(atPath: bin.folder + "/put-back.log")
        try FileManager.default.removeItem(atPath: bin.folder + "/swapped.log")
        try write("swapped.log")

        let report = bin.empty(confirmed, openFiles: OpenFiles(processes: []))
        #expect(report.moved == [bin.folder + "/old.log"])
        #expect(report.failed.map(\.path) == [bin.folder + "/swapped.log"])
        #expect(Set(try bin.contents()) == [bin.folder + "/arrived.log", bin.folder + "/swapped.log"])
    }
}
