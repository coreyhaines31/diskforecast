import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

struct ScreenCaptureNameTests {
    @Test(arguments: [
        "Screenshot 2026-12-07 at 10.00.00.png",
        "Screenshot 2026-12-07 at 9.05.03 AM.png",
        "Screenshot 2026-12-07 at 9.05.03\u{202F}PM.png",
        "Screenshot 2026-12-07 at 10.00.00 (2).png",
        "Screenshot 2026-12-07 at 10.00.00 2.jpg",
        "Screen Shot 2018-03-01 at 4.12.55 PM.png",
        "CleanShot 2026-12-07 at 10.00.00@2x.png",
        "SCR-20261207-abcd.png",
        "Screenshot_20261207-101500.png",
        "screenshot 2026-12-07 at 10.00.00.PNG"
    ])
    func screenshotDefaults(name: String) {
        #expect(ScreenCapture.kind(ofFileNamed: name) == (name.hasPrefix("screenshot ") ? nil : .screenshot))
    }

    @Test(arguments: [
        "Screen Recording 2026-12-07 at 10.00.00.mov",
        "Screen Recording 2026-12-07 at 9.05.03 PM.mov",
        "ScreenRecording_12-07-2026 10-00-00_1.MP4",
        "RPReplay_Final1701936000.MP4",
        "CleanShot 2026-12-07 at 10.00.00.mp4",
        "Kapture 2026-12-07 at 10.00.00.webm"
    ])
    func recordingDefaults(name: String) {
        #expect(ScreenCapture.kind(ofFileNamed: name) == .recording)
    }

    @Test(arguments: [
        // Camera clips and photos.
        "IMG_1234.MOV", "IMG_1234.HEIC", "VID_20261207_101500.mp4",
        // Renamed, or a capture's name with something added.
        "Login bug repro.mov", "Screenshot of pricing page.png", "Screenshot 2026-12-07 at 10.00.00 - final.png",
        "Screen Recording.mov",
        // The right name with the wrong kind of file.
        "Screen Recording 2026-12-07 at 10.00.00.png", "Screenshot 2026-12-07 at 10.00.00.pdf",
        "Screenshot 2026-12-07 at 10.00.00.mov", "ScreenRecording_12-07-2026 10-00-00_1.png"
    ])
    func otherNames(name: String) {
        #expect(ScreenCapture.kind(ofFileNamed: name) == nil)
    }
}

struct ScreenCaptureCatalogTests {
    let home: String
    let now = Date()

    init() throws {
        let base = TestFolders.make("DiskForecastCaptures")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        home = Trasher.resolved(base.path)
    }

    @discardableResult
    private func write(_ relativePath: String, bytes: Int, daysOld: Double = 60) throws -> String {
        let url = URL(filePath: home + "/" + relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var data = Data(count: bytes)
        data.withUnsafeMutableBytes { arc4random_buf($0.baseAddress, bytes) }
        try data.write(to: url)
        try FileManager.default.setAttributes(
            [.modificationDate: now.addingTimeInterval(-daysOld * 86_400)], ofItemAtPath: url.path
        )
        return url.path
    }

    private func items() async -> [String: CleanupItem] {
        let scan = await DiskScanner(options: .init(root: URL(filePath: home))).scan()
        let items = CleanupCatalog(home: home, now: now).items(from: scan)
        return Dictionary(items.map { ($0.id, $0) }) { first, _ in first }
    }

    @Test func listsDefaultNamedRecordingsAndLeavesCameraClipsAndRenamedOnes() async throws {
        let recording = try write("Documents/ScreenRecording_12-07-2026 10-00-00_1.MP4", bytes: 6_000_000)
        let desktop = try write("Desktop/Screen Recording 2026-10-01 at 10.00.00.mov", bytes: 3_000_000)
        try write("Movies/IMG_1234.MOV", bytes: 5_000_000)
        try write("Desktop/Login bug repro.mov", bytes: 5_000_000)
        // Made this week: probably still in use.
        try write("Desktop/Screen Recording 2026-12-07 at 11.00.00.mov", bytes: 5_000_000, daysOld: 1)

        let items = await items()
        let item = try #require(items[ScreenCapture.recordingsItem])
        #expect(item.group == .worthALook)
        #expect(item.action == .trash)
        #expect(item.entries.map(\.path) == [recording, desktop])
        let first = try #require(item.entries.first)
        #expect(first.bytes >= 6_000_000 && first.bytes < 6_200_000)
        #expect(first.detail?.hasPrefix("Recorded 2 months ago · in Documents") == true)
        #expect(first.date.map { abs($0.timeIntervalSince(now) + 60 * 86_400) < 5 } == true)
        // Nothing here is a download the broader rule should list again.
        #expect(items["downloads"] == nil)
    }

    @Test func listsScreenshotsOnlyOnceTheyAddUp() async throws {
        for index in 0..<9 {
            try write("Desktop/Screenshot 2026-10-0\(index + 1) at 10.00.00.png", bytes: 2_000_000)
        }
        #expect(await items()[ScreenCapture.screenshotsItem] == nil)
        try write("Desktop/Screenshots/Screenshot 2026-09-01 at 10.00.00.png", bytes: 2_000_000)
        try write("Downloads/Screen Shot 2019-09-01 at 4.00.00 PM.png", bytes: 2_000_000)
        let item = try #require(await items()[ScreenCapture.screenshotsItem])
        #expect(item.entries.count == 11)
        // A folder named for screenshots is still where captures land, not the person's own filing.
        #expect(await items()[ScreenCapture.filedItem] == nil)
    }

    @Test func keepsRecordingsAheadOfManyTinyScreenshots() async throws {
        for index in 0..<11 {
            try write("Desktop/Screenshot 2026-09-\(10 + index) at 10.00.00.png", bytes: 2_000_000)
        }
        let recording = try write("Downloads/Screen Recording 2026-09-01 at 10.00.00.mov", bytes: 40_000_000)
        let scan = await DiskScanner(options: .init(root: URL(filePath: home))).scan()
        let listed = CleanupCatalog(home: home, now: now).items(from: scan)
            .filter { ScreenCapture.items.contains($0.id) }
        #expect(listed.map(\.id) == [ScreenCapture.recordingsItem, ScreenCapture.screenshotsItem])
        #expect(listed.first?.entries.first?.path == recording)
    }

    @Test func listsCapturesInOwnFoldersApartAndSkipsProjects() async throws {
        let reference = "Documents/Client Work/Reference/"
        for index in 0..<11 {
            try write(reference + "Screenshot 2026-09-\(10 + index) at 10.00.00.png", bytes: 2_000_000)
        }
        let filedRecording = try write(reference + "Screen Recording 2026-09-01 at 10.00.00.mov", bytes: 30_000_000)
        // A project's own docs, and a build folder, aren't reviewed.
        try FileManager.default.createDirectory(
            atPath: home + "/Documents/app/.git", withIntermediateDirectories: true
        )
        try write("Documents/app/docs/Screen Recording 2026-09-01 at 10.00.00.mov", bytes: 30_000_000)
        try write("Documents/app/node_modules/pkg/Screenshot 2026-09-01 at 10.00.00.png", bytes: 30_000_000)
        try write("Pictures/Photos Library.photoslibrary/Screenshot 2026-09-01 at 10.00.00.png", bytes: 30_000_000)

        let items = await items()
        #expect(items[ScreenCapture.recordingsItem] == nil)
        #expect(items[ScreenCapture.screenshotsItem] == nil)
        let filed = try #require(items[ScreenCapture.filedItem])
        #expect(filed.entries.count == 12)
        #expect(filed.entries.first?.path == filedRecording)
        #expect(filed.entries.allSatisfy { $0.detail?.contains("kept in Documents/Client Work/Reference") == true })
    }

    @Test func countsWhatHardLinksAndClonesWouldActuallyFree() async throws {
        let plain = try write("Desktop/Screen Recording 2026-09-01 at 10.00.00.mov", bytes: 3_000_000)
        let linked = try write("Desktop/Screen Recording 2026-09-02 at 10.00.00.mov", bytes: 3_000_000)
        let cloned = try write("Desktop/Screen Recording 2026-09-03 at 10.00.00.mov", bytes: 3_000_000)
        let elsewhere = TestFolders.make("DiskForecastCaptureCopies")
        try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: true)
        #expect(link(linked, elsewhere.path + "/linked.mov") == 0)
        #expect(clonefile(cloned, elsewhere.path + "/cloned.mov", 0) == 0)

        let entries = try #require(await items()[ScreenCapture.recordingsItem]).entries
        let byPath = Dictionary(uniqueKeysWithValues: entries.map { ($0.path, $0) })
        #expect(byPath[plain].map { $0.bytes >= 3_000_000 } == true)
        #expect(byPath[plain]?.detail?.contains(CleanupCatalog.sharedStorageNote) == false)
        for shared in [linked, cloned] {
            #expect(byPath[shared].map { $0.bytes < 3_000_000 } == true)
            #expect(byPath[shared]?.detail?.contains(CleanupCatalog.sharedStorageNote) == true)
        }
        #expect(entries.first?.path == plain)
    }

    @Test func holdsBackARecordingThatsOpen() async throws {
        let open = try write("Movies/Screen Recording 2026-09-01 at 10.00.00.mov", bytes: 2_000_000)
        let other = try write("Movies/Screen Recording 2026-09-02 at 10.00.00.mov", bytes: 2_000_000)
        let entries = try #require(await items()[ScreenCapture.recordingsItem]).entries
        let openFiles = OpenFiles(programs: [
            OpenFiles.Program(name: "QuickTime Player", paths: ["/System/Applications/QuickTime Player.app", open])
        ])
        let use = ActiveUse.check(entries, openFiles: openFiles, home: home)
        #expect(use.blocked.map(\.path) == [open])
        #expect(use.eligible.map(\.path) == [other])
    }

    @Test func filtersTheReportByAge() throws {
        let entries = [
            CleanupEntry(path: home + "/Desktop/old.png", bytes: 300, date: now.addingTimeInterval(-40 * 86_400)),
            CleanupEntry(path: home + "/Desktop/recent.png", bytes: 200, date: now.addingTimeInterval(-29 * 86_400)),
            CleanupEntry(path: home + "/Library/Logs/undated", bytes: 100)
        ]
        let item = CleanupItem(
            id: ScreenCapture.screenshotsItem, title: "", explanation: "", group: .worthALook, action: .trash,
            entries: entries
        )
        let report = try CLICleanupReport(
            items: [item], query: CLICleanupQuery(olderThanDays: 30), home: home, scannedAt: now, scanning: false,
            now: now
        )
        #expect(report.candidates?.map(\.path) == [home + "/Desktop/old.png"])
        #expect(report.candidates?.first?.date == entries[0].date)
        #expect(report.total.candidates == 3)
    }
}
