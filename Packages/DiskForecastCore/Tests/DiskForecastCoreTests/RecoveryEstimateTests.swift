import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

struct RecoveryEstimateTests {
    let base: URL

    init() throws {
        base = URL(filePath: Trasher.resolved(TestFolders.make("Recovery").path))
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    }

    private func write(_ relative: String, bytes: Int) throws -> String {
        let url = base.appending(path: relative)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 7, count: bytes).write(to: url)
        return url.path
    }

    private func link(_ existing: String, as relative: String) throws -> String {
        let url = base.appending(path: relative)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.linkItem(atPath: existing, toPath: url.path)
        return url.path
    }

    private func allocated(_ path: String) -> Int64 {
        var info = stat()
        return lstat(path, &info) == 0 ? Int64(info.st_blocks) * 512 : 0
    }

    private func path(_ relative: String) -> String { base.appending(path: relative).path }

    // MARK: Hard links, read from disk

    @Test func aFileLinkedTwiceComesBackOnlyWhenBothLinksAreSelected() throws {
        let first = try write("a/shared.bin", bytes: 200_000)
        _ = try link(first, as: "b/shared.bin")
        let size = allocated(first)

        let one = RecoveryWalk.estimate([path("a")])
        #expect(one.recoverableBytes == 0)
        #expect(one.linkedOutsideBytes == size)

        let both = RecoveryWalk.estimate([path("a"), path("b")])
        #expect(both.recoverableBytes == size)
        #expect(both.linkedInsideBytes == size)
        #expect(both.linkedOutsideBytes == 0)
        #expect(both.files == 1)
        #expect(both.isExact)
    }

    @Test func aLinkOutsideEverythingSelectedOrScannedKeepsTheFile() throws {
        // The other link sits in a folder no selection or scan covers, like another volume's
        // worth of checkouts; the link count still says it's there.
        let inside = try write("selected/data.bin", bytes: 100_000)
        let elsewhere = TestFolders.make("Elsewhere")
        try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: true)
        try FileManager.default.linkItem(atPath: inside, toPath: elsewhere.appending(path: "data.bin").path)
        let own = try write("selected/own.bin", bytes: 50_000)

        let estimate = RecoveryWalk.estimate([path("selected")])
        #expect(estimate.linkedOutsideBytes == allocated(inside))
        #expect(estimate.recoverableBytes == allocated(own))
    }

    @Test func pnpmFilesLinkedFromTheStoreStayUnlessTheStoreGoesToo() throws {
        let stored = try write("pnpm-store/v3/files/ab/123", bytes: 300_000)
        _ = try link(stored, as: "app/node_modules/.pnpm/left-pad/index.js")
        _ = try link(stored, as: "api/node_modules/.pnpm/left-pad/index.js")
        let unique = try write("app/node_modules/.bin-cache", bytes: 40_000)
        let size = allocated(stored)

        let oneProject = RecoveryWalk.estimate([path("app/node_modules")])
        #expect(oneProject.recoverableBytes == allocated(unique))
        #expect(oneProject.linkedOutsideBytes == size)

        // Both projects' installs still leave the store's link.
        let bothProjects = RecoveryWalk.estimate([path("app/node_modules"), path("api/node_modules")])
        #expect(bothProjects.linkedOutsideBytes == size)
        #expect(bothProjects.recoverableBytes == allocated(unique))

        let withStore = RecoveryWalk.estimate([path("app"), path("api"), path("pnpm-store")])
        #expect(withStore.recoverableBytes == size + allocated(unique))
        #expect(withStore.linkedOutsideBytes == 0)
    }

    @Test func aParentAndItsChildSelectedTogetherCountOnce() throws {
        let file = try write("build/cache/blob", bytes: 120_000)
        let estimate = RecoveryWalk.estimate([path("build"), path("build/cache"), path("build/cache/blob")])
        #expect(estimate.recoverableBytes == allocated(file))
        #expect(estimate.files == 1)
        #expect(RecoveryEstimate.outermost(["/a/b", "/a", "/a/", "/ab"]) == ["/a", "/ab"])
    }

    @Test func entriesListedElsewhereInsideTheSelectionAreNamed() {
        // Like a Homebrew download listed under Disk images while the Homebrew cache is selected.
        let listed = ["/c/Homebrew", "/c/Homebrew/downloads/chrome.dmg", "/c/HomebrewX/a", "/c/pip"]
        #expect(RecoveryEstimate.carriedAlong(selected: ["/c/Homebrew", "/c/pip"], listed: listed)
            == ["/c/Homebrew/downloads/chrome.dmg"])
        // Selected too, so it isn't carried along: the walk reads it once either way.
        #expect(RecoveryEstimate.carriedAlong(
            selected: ["/c/Homebrew", "/c/Homebrew/downloads/chrome.dmg"], listed: listed
        ).isEmpty)
        let estimate = CLIRecoveryEstimate(RecoveryEstimate(), snapshotsChecked: true, carriedAlong: [listed[1]])
        #expect(estimate.explanation.last?.contains("chrome.dmg") == true)
    }

    @Test func aMissingPathIsNotCountedAndSaysSo() {
        let estimate = RecoveryWalk.estimate([path("gone")])
        #expect(estimate.recoverableBytes == 0)
        #expect(estimate.unreadableCount == 1)
        #expect(!estimate.isExact)
    }

    @Test func aDeadlineThatPassedLeavesItIncomplete() throws {
        _ = try write("slow/blob", bytes: 10_000)
        let estimate = RecoveryWalk.estimate([path("slow")], deadline: .distantPast)
        #expect(!estimate.complete)
        #expect(!estimate.isExact)
    }

    @Test func aRealCloneCountsItsSharedBlocksOnceAsUnknown() throws {
        let original = try write("clones/original.bin", bytes: 1_000_000)
        let copy = path("clones/copy.bin")
        // Only APFS clones; elsewhere there's nothing to check.
        guard clonefile(original, copy, 0) == 0 else { return }
        let estimate = RecoveryWalk.estimate([path("clones")])
        let size = allocated(original)
        // Two files of one family, sharing every block: none of it is promised, and it's counted
        // once, not twice.
        #expect(estimate.recoverableBytes + estimate.cloneSharedBytes <= size)
        #expect(estimate.cloneSharedBytes > 0)
        #expect(!estimate.isExact)
    }

    // MARK: Clones and snapshots, from file records

    @Test func clonesGiveBackTheirPrivateBytesAndMarkTheSharedPartUnknown() {
        let files = [
            RecoveryEstimate.File(path: "/x/a", fileID: 1, allocatedBytes: 1_000, cloneID: 9, cloneReferences: 2,
                                  privateBytes: 0),
            RecoveryEstimate.File(path: "/x/b", fileID: 2, allocatedBytes: 1_200, cloneID: 9, cloneReferences: 2,
                                  privateBytes: 200),
            RecoveryEstimate.File(path: "/x/c", fileID: 3, allocatedBytes: 500)
        ]
        let estimate = RecoveryEstimate(files: files)
        #expect(estimate.privateBytes == 700)
        #expect(estimate.cloneSharedBytes == 1_000)
        #expect(estimate.recoverableBytes == 700)
        #expect(!estimate.isExact)
        // One clone alone: still its private part only, never the shared blocks.
        #expect(RecoveryEstimate(files: [files[1]]).recoverableBytes == 200)
        // A clone whose private size couldn't be read promises nothing.
        var unread = files[1]
        unread.privateBytes = nil
        #expect(RecoveryEstimate(files: [unread]).recoverableBytes == 0)
    }

    @Test func whatASnapshotStillHoldsComesBackOnlyOnceItsGone() {
        let snapshot = Date(timeIntervalSince1970: 1_000_000)
        let files = [
            RecoveryEstimate.File(path: "/x/old", fileID: 1, allocatedBytes: 4_000, created: snapshot - 86_400),
            RecoveryEstimate.File(path: "/x/new", fileID: 2, allocatedBytes: 1_000, created: snapshot + 60)
        ]
        let estimate = RecoveryEstimate(files: files, snapshots: [snapshot - 999_999, snapshot])
        #expect(estimate.snapshotHeldBytes == 4_000)
        #expect(estimate.recoverableBytes == 1_000)
        #expect(estimate.explanation.contains { $0.contains("local snapshots") })
        #expect(RecoveryEstimate(files: files).recoverableBytes == 5_000)
    }

    @Test func aPathListedTwiceAndLinksSeenTwiceCountOnce() {
        let link = RecoveryEstimate.File(path: "/x/a", fileID: 5, linkCount: 2, allocatedBytes: 800)
        var other = link
        other.path = "/y/a"
        #expect(RecoveryEstimate(files: [link, link]).linkedOutsideBytes == 800)
        let both = RecoveryEstimate(files: [link, other, link])
        #expect(both.linkedInsideBytes == 800)
        #expect(both.files == 1)
    }

    @Test func theReportKeepsTheEstimateApartFromTheListedSize() throws {
        var report = CLITrashReport(confirmed: false, paths: ["/x"], bytes: 9_000)
        let estimate = RecoveryEstimate(files: [RecoveryEstimate.File(path: "/x/a", fileID: 1, allocatedBytes: 100)])
        report.recovery = CLIRecoveryEstimate(estimate, snapshotsChecked: false)
        let data = try CLIProtocol.encoder().encode(report)
        let decoded = try CLIProtocol.decoder().decode(CLITrashReport.self, from: data)
        #expect(decoded.bytes == 9_000)
        #expect(decoded.recovery?.recoverableBytes == 100)
        #expect(decoded.recovery?.exact == false)
        // Older answers without the field still decode.
        let old = try CLIProtocol.decoder().decode(
            CLITrashReport.self, from: Data(#"{"confirmed":false,"paths":[],"bytes":0,"failed":[]}"#.utf8)
        )
        #expect(old.recovery == nil)
    }
}

struct LocalSnapshotDateTests {
    @Test func snapshotNamesBecomeDates() throws {
        let utc = try #require(TimeZone(identifier: "UTC"))
        let dates = LocalSnapshots.dates(["2026-10-05-101530", "not-a-date"], timeZone: utc)
        #expect(dates == [Date(timeIntervalSince1970: 1_791_195_330)])
    }
}
