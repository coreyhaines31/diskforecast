@testable import DiskForecastCore
import Foundation
import Testing

struct ScanTimelineTests {
    let gigabyte: Int64 = 1_000_000_000
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }()
    /// 2026-12-07 08:00 in Los Angeles, in whole seconds, as the saved file keeps them.
    let morning = Date(timeIntervalSince1970: 1_796_659_200)

    private func at(_ hours: Double) -> Date { morning.addingTimeInterval(hours * 3_600) }

    private func snapshot(free: Int64, cache: Int64, at date: Date) -> FolderSnapshot {
        var snapshot = FolderSnapshot(
            day: calendar.startOfDay(for: date), homeBytes: 100 * gigabyte + cache, freeBytes: free,
            folders: ["Library": 20 * gigabyte + cache, "Library/Caches": cache, "code": 30 * gigabyte]
        )
        snapshot.measuredAt = date
        return snapshot
    }

    private func scan(
        _ timeline: inout ScanTimeline, free: Int64, cache: Int64, at date: Date, complete: Bool = true,
        calendar: Calendar? = nil
    ) {
        timeline.recordScan(
            snapshot(free: free, cache: cache, at: date), startedAt: date.addingTimeInterval(-90), finishedAt: date,
            measuredAt: date, complete: complete, calendar: calendar ?? self.calendar
        )
    }

    @Test func keepsAFillCleanupRefillDayApartAndAttributesTheCleanup() throws {
        var timeline = ScanTimeline()
        scan(&timeline, free: 60 * gigabyte, cache: 5 * gigabyte, at: at(0))
        // Routine scans while nothing much changes collapse into the latest one.
        scan(&timeline, free: 59 * gigabyte, cache: 6 * gigabyte, at: at(1))
        scan(&timeline, free: 59 * gigabyte, cache: 6 * gigabyte, at: at(2))
        // Something fills 40 GB.
        scan(&timeline, free: 19 * gigabyte, cache: 46 * gigabyte, at: at(3))
        timeline.recordCleanup(
            TimelineCleanup(source: "cli", action: .purge, batch: "20261207-190000-abc123", items: 3,
                            bytes: 30 * gigabyte, measuredFreedBytes: 30 * gigabyte, freeBytesBefore: 19 * gigabyte),
            freeBytes: 49 * gigabyte, at: at(3.5), calendar: calendar
        )
        scan(&timeline, free: 49 * gigabyte, cache: 16 * gigabyte, at: at(4))
        // And it fills again the same afternoon.
        scan(&timeline, free: 21 * gigabyte, cache: 44 * gigabyte, at: at(6))

        let day = timeline.events(on: "2026-12-07")
        #expect(day.map(\.reason) == [.first, .routine, .materialChange, .cleanup, .afterCleanup, .materialChange])
        #expect(day[1].measuredAt == at(2))
        #expect(day.allSatisfy { $0.timeZone == "America/Los_Angeles" })

        // Around the cleanup: the scan before it still has its own folder readings.
        let around = timeline.scans(around: at(3.5))
        let before = try #require(around.before)
        let after = try #require(around.after)
        #expect(before.measuredAt == at(3) && after.measuredAt == at(4))
        #expect(before.scanStartedAt == at(3).addingTimeInterval(-90))
        let changes = FolderChanges.changes(from: try #require(before.snapshot), to: try #require(after.snapshot),
                                            under: "Library")
        #expect(changes.map(\.path) == ["Library/Caches"])
        #expect(changes.first?.delta == -30 * gigabyte)

        let cleaned = timeline.attribution(from: before, to: after)
        #expect(cleaned.freeBytesChange == 30 * gigabyte)
        #expect(cleaned.appOwnedBytes == 30 * gigabyte && cleaned.unknownBytes == 0)
        #expect(cleaned.cleanups.first?.batch == "20261207-190000-abc123")
        // The refill wasn't anything Disk Forecast did.
        let refill = timeline.attribution(from: after, to: day[5])
        #expect(refill.appOwnedBytes == 0 && refill.unknownBytes == -28 * gigabyte)
    }

    @Test func recordsAMeasuredStepAsAnAppOwnedCleanup() {
        var timeline = ScanTimeline()
        scan(&timeline, free: 20 * gigabyte, cache: 30 * gigabyte, at: at(0))
        let moved = CLIReclaimStep(
            phase: .trash, estimatedBytes: 10 * gigabyte, trashedBytes: 10 * gigabyte, freeBytesBefore: 20 * gigabyte,
            freeBytesAfter: 20 * gigabyte, measuredBefore: at(1), measuredAfter: at(1)
        )
        let purged = CLIReclaimStep(
            phase: .purge, estimatedBytes: 10 * gigabyte, removedBytes: 10 * gigabyte, freeBytesBefore: 20 * gigabyte,
            freeBytesAfter: 29 * gigabyte, measuredBefore: at(2), measuredAfter: at(2.1)
        )
        timeline.recordCleanup(moved, source: "cli", batch: "b1", items: 2, calendar: calendar)
        timeline.recordCleanup(purged, source: "cli", batch: "b1", items: 2, calendar: calendar)
        scan(&timeline, free: 29 * gigabyte, cache: 20 * gigabyte, at: at(3))
        let cleanups = timeline.events.compactMap(\.cleanup)
        #expect(cleanups.map(\.action) == [.trash, .purge])
        #expect(cleanups.map(\.measuredFreedBytes) == [nil, 9 * gigabyte])
        #expect(timeline.events[2].measuredAt == at(2.1) && timeline.events[2].freeBytes == 29 * gigabyte)
        let split = timeline.attribution(from: timeline.events[0], to: timeline.events[3])
        #expect(split.appOwnedBytes == 9 * gigabyte && split.unknownBytes == 0)
    }

    @Test func survivesARestart() throws {
        let file = TestFolders.make("DiskForecastTimeline").appending(path: "Timeline/timeline.json")
        let store = ScanTimelineStore(file: file)
        store.update { scan(&$0, free: 60 * gigabyte, cache: gigabyte, at: at(0)) }
        store.update { scan(&$0, free: 30 * gigabyte, cache: 31 * gigabyte, at: at(1)) }
        let reopened = ScanTimelineStore(file: file).load()
        #expect(reopened.events.map(\.measuredAt) == [at(0), at(1)])
        #expect(reopened.events.last?.folders?["Library/Caches"] == 31 * gigabyte)
        // Nothing to record leaves the file as it was.
        let saved = try Data(contentsOf: file)
        store.update { $0.recordFreeSpace(29 * gigabyte, at: at(2), calendar: calendar) }
        #expect(try Data(contentsOf: file) == saved)
    }

    @Test func keepsMeasurementTimesThroughClockAndTimeZoneChanges() {
        var timeline = ScanTimeline()
        scan(&timeline, free: 60 * gigabyte, cache: gigabyte, at: at(10))
        // Flying to Tokyo: 19:00 in Los Angeles is already noon the next day there.
        var tokyo = calendar
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        scan(&timeline, free: 50 * gigabyte, cache: 11 * gigabyte, at: at(11), calendar: tokyo)
        #expect(timeline.events.map(\.day) == ["2026-12-07", "2026-12-08"])
        #expect(timeline.events.last?.timeZone == "Asia/Tokyo")
        // The clock is set back a day: nothing ages out, and the reading lands in time order.
        scan(&timeline, free: 40 * gigabyte, cache: 21 * gigabyte, at: at(-24))
        #expect(timeline.events.map(\.measuredAt) == [at(-24), at(10), at(11)])
    }

    @Test func neverLetsAnIncompleteScanReplaceACompleteOne() {
        var timeline = ScanTimeline()
        scan(&timeline, free: 60 * gigabyte, cache: gigabyte, at: at(0))
        scan(&timeline, free: 60 * gigabyte, cache: gigabyte, at: at(1))
        scan(&timeline, free: 60 * gigabyte, cache: gigabyte, at: at(2), complete: false)
        #expect(timeline.events.map(\.measuredAt) == [at(0), at(1)])
        // A large change is kept even from an incomplete scan, and says it's incomplete.
        scan(&timeline, free: 40 * gigabyte, cache: gigabyte, at: at(3), complete: false)
        #expect(timeline.events.last?.reason == .materialChange)
        #expect(timeline.events.last?.complete == false)
    }

    @Test func recordsCriticalCrossingsBothWays() {
        var timeline = ScanTimeline()
        scan(&timeline, free: 8 * gigabyte, cache: gigabyte, at: at(0))
        let readings: [Int64] = [7 * gigabyte, 4 * gigabyte, 3 * gigabyte, gigabyte / 2, 9 * gigabyte]
        let recorded = readings.enumerated().map { index, free in
            timeline.recordFreeSpace(free, at: at(Double(index + 1)), calendar: calendar)
        }
        #expect(recorded == [false, true, false, true, true])
        #expect(timeline.events.map(\.kind) == [.scan, .freeSpace, .freeSpace, .freeSpace])
        // A scan that crosses a floor is kept for it.
        scan(&timeline, free: 3 * gigabyte, cache: gigabyte, at: at(6))
        #expect(timeline.events.last?.reason == .critical)
    }

    @Test func staysWithinItsLimits() throws {
        var timeline = ScanTimeline()
        // Old events age out, counted from the newest.
        scan(&timeline, free: 60 * gigabyte, cache: gigabyte, at: at(-24 * 20))
        scan(&timeline, free: 60 * gigabyte, cache: gigabyte, at: at(0))
        #expect(timeline.events.map(\.measuredAt) == [at(0)])

        // Free space swinging every hour for days keeps at most maxEvents.
        for hour in 1...300 {
            scan(&timeline, free: (hour.isMultiple(of: 2) ? 60 : 50) * gigabyte, cache: gigabyte, at: at(Double(hour)))
        }
        #expect(timeline.events.count == ScanTimeline.maxEvents)
        #expect(timeline.events.last?.measuredAt == at(300))

        // Big folder readings: the oldest lose theirs first, keeping their free-space reading.
        var big = ScanTimeline()
        let folders = Dictionary(uniqueKeysWithValues: (0..<2_000).map { ("code/project-\($0)", Int64($0)) })
        for hour in 0..<60 {
            var reading = snapshot(free: (hour.isMultiple(of: 2) ? 60 : 50) * gigabyte, cache: gigabyte, at: at(0))
            reading.folders = folders
            big.recordScan(reading, startedAt: at(Double(hour)), finishedAt: at(Double(hour)),
                           measuredAt: at(Double(hour)), complete: true, calendar: calendar)
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        #expect(try encoder.encode(big).count <= ScanTimeline.maxBytes + 1_000)
        #expect(big.events.count == 60)
        #expect(big.events.first?.folders == nil && big.events.first?.foldersDropped == true)
        #expect(big.events.last?.folders?.count == 2_000)
    }

    @Test func readsDailySnapshotsSavedWithoutAMeasurementTime() throws {
        let saved = #"{"day":"2026-12-07T08:00:00Z","folders":{"code":5},"freeBytes":9,"homeBytes":5}"#
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let old = try decoder.decode(FolderSnapshot.self, from: Data(saved.utf8))
        #expect(old.measuredAt == nil)
        #expect(old.unmeasured == nil)
        // New ones keep the time they were measured beside their day.
        let tree = ScanTree(rootPath: "/h", names: [""], parents: [0], children: [[]], ownBytes: [0])
        let new = FolderSnapshot(tree: tree, freeBytes: 1, at: at(3), calendar: calendar)
        #expect(new.measuredAt == at(3))
        #expect(new.day == calendar.startOfDay(for: at(3)))
    }
}
