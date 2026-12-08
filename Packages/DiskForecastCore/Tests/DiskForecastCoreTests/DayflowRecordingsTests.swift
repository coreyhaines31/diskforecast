import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

/// Dayflow keeps its recordings beside its database, backups, and settings in one Application
/// Support folder. Only the recordings of days that are over are listed, one entry per day.
struct DayflowRecordingsTests {
    let home: URL
    let now = Date()
    let dayflow = "Library/Application Support/Dayflow"
    let oldDay: Date
    let oldStamp: String

    init() throws {
        let base = TestFolders.make("DayflowHome")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        home = URL(filePath: Trasher.resolved(base.path))
        oldDay = Calendar.current.startOfDay(for: now.addingTimeInterval(-40 * 86_400))
        oldStamp = Self.stamp(oldDay, "yyyyMMdd")
    }

    static func stamp(_ date: Date, _ format: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    private func write(_ relative: String, bytes: Int = 800_000, modified: Date) throws {
        let url = home.appending(path: relative)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var data = Data(count: bytes)
        data.withUnsafeMutableBytes { arc4random_buf($0.baseAddress, bytes) }
        try data.write(to: url)
        try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
    }

    /// Three segments from a day long gone, one being written right now, a timelapse folder from
    /// an older version, and everything Dayflow and other apps keep that must stay.
    private func makeFixtures() throws -> (old: [String], active: String) {
        let old = (0..<3).map { "\(dayflow)/recordings/\(oldStamp)_10\($0)500123.mp4" }
        for path in old { try write(path, modified: oldDay.addingTimeInterval(36_000)) }
        let active = "\(dayflow)/recordings/\(Self.stamp(now, "yyyyMMdd_HHmmss"))000.mp4"
        try write(active, modified: now)
        let folder = Self.stamp(oldDay, "yyyy-MM-dd")
        try write("\(dayflow)/timelapses/\(folder)/42_timelapse.mp4", bytes: 2_000_000, modified: oldDay)
        // A day folder that holds something besides recordings is left alone.
        try write("\(dayflow)/timelapses/2025-01-02/notes.json", bytes: 2_000_000, modified: oldDay)
        try write("\(dayflow)/chunks.sqlite", bytes: 2_000_000, modified: oldDay)
        try write("\(dayflow)/chunks.sqlite-wal", bytes: 2_000_000, modified: now)
        try write("\(dayflow)/backups/chunks_2025-01-02_101500.sqlite", bytes: 2_000_000, modified: oldDay)
        try write("\(dayflow)/recordings/\(oldStamp)_index.json", bytes: 2_000_000, modified: oldDay)
        try write("Library/Application Support/OtherRecorder/recordings/\(oldStamp)_101500123.mp4",
                  bytes: 2_000_000, modified: oldDay)
        return (old.map { home.path + "/" + $0 }, home.path + "/" + active)
    }

    private func dayflowItem() async throws -> CleanupItem {
        let scan = await DiskScanner(options: .init(root: home)).scan()
        let items = CleanupCatalog(home: home.path, now: now).items(from: scan)
        return try #require(items.first { $0.id == "dayflow" })
    }

    @Test func listsEachFinishedDayOfRecordingsAndNothingElse() async throws {
        let (old, active) = try makeFixtures()
        let item = try await dayflowItem()
        #expect(item.group == .worthALook)
        #expect(item.action == .trash)
        #expect(item.entries.count == 2)

        let recordings = try #require(item.entries.first { $0.path.contains("/recordings/") })
        #expect(([recordings.path] + recordings.companions).sorted() == old)
        #expect(recordings.bytes >= 3 * 800_000)
        #expect(recordings.name.hasPrefix("Recordings from "))
        #expect(recordings.detail?.hasPrefix("3 files, ") == true)

        let timelapse = try #require(item.entries.first { $0.path.contains("/timelapses/") })
        #expect(timelapse.path == home.path + "/\(dayflow)/timelapses/" + Self.stamp(oldDay, "yyyy-MM-dd"))
        #expect(timelapse.name.hasPrefix("Timelapses from "))

        let listed = item.entries.flatMap { [$0.path] + $0.companions }
        #expect(!listed.contains(active))
        #expect(!listed.contains { $0.hasSuffix(".sqlite") || $0.contains("sqlite-") || $0.contains("/backups") })
        #expect(!listed.contains { $0.hasSuffix(".json") || $0.contains("2025-01-02") || $0.contains("OtherRecorder") })
        #expect(!listed.contains(home.path + "/" + dayflow))
        #expect(!listed.contains(home.path + "/" + dayflow + "/recordings"))
    }

    /// Moving a day keeps whatever Dayflow has open, and everything that isn't a recording.
    @Test func trashKeepsWhatDayflowHasOpen() async throws {
        let (old, active) = try makeFixtures()
        let item = try await dayflowItem()
        let openFiles = OpenFiles(processes: [("Dayflow", [old[1], active])])
        let trasher = TestFolders.trasher(home: home.path, agentScratch: "/nonexistent", userTemp: "/nonexistent")
        let report = trasher.trash(item.entries, openFiles: openFiles)

        #expect(report.failed.map(\.path) == [old[1]])
        #expect(report.failed.first?.reason.contains("Dayflow is using it") == true)
        #expect(Set(report.moved).isSuperset(of: [old[0], old[2]]))
        for kept in [old[1], active] { #expect(FileManager.default.fileExists(atPath: kept)) }
        for kept in ["chunks.sqlite", "chunks.sqlite-wal", "backups", "recordings"] {
            #expect(FileManager.default.fileExists(atPath: home.path + "/\(dayflow)/" + kept))
        }
    }

    @Test func leavesTodayAndRecentChangesOut() async throws {
        let today = Calendar.current.startOfDay(for: now)
        // Yesterday, but still being written a moment ago, as just after midnight.
        let yesterday = today.addingTimeInterval(-3_600)
        try write("\(dayflow)/recordings/\(Self.stamp(yesterday, "yyyyMMdd"))_235900000.mp4",
                  bytes: 2_000_000, modified: now.addingTimeInterval(-60))
        try write("\(dayflow)/recordings/\(Self.stamp(today, "yyyyMMdd"))_000100000.mp4",
                  bytes: 2_000_000, modified: now.addingTimeInterval(-3_600))
        let scan = await DiskScanner(options: .init(root: home)).scan()
        let items = CleanupCatalog(home: home.path, now: now).items(from: scan)
        #expect(items.first { $0.id == "dayflow" } == nil)
    }

    @Test func readsTheDayFromItsName() {
        let expected = Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 3))
        #expect(CleanupCatalog.dayflowDay(fileName: "20261003_101500123.mp4") == expected)
        #expect(CleanupCatalog.dayflowDay(folderName: "2026-10-03") == expected)
        #expect(CleanupCatalog.dayflowDay(fileName: "20261340_101500123.mp4") == nil)
        #expect(CleanupCatalog.dayflowDay(fileName: "chunk.mp4") == nil)
        #expect(CleanupCatalog.dayflowDay(folderName: "backups") == nil)
    }
}
