import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

/// Fixtures stand in for ~/Library/CloudStorage in this run's temporary folder. Real placeholders
/// need a provider, so files named `*.placeholder` are reported as online-only through `isDataless`.
struct CloudStorageInspectorTests {
    private let megabyte = 1_000_000

    private func makeFolder() throws -> URL {
        let folder = TestFolders.make("CloudStorage")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func write(_ folder: URL, _ relative: String, bytes: Int) throws {
        let url = folder.appending(path: relative)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 1, count: bytes).write(to: url)
    }

    private func inspect(_ folder: URL, live: Set<String> = []) -> [CloudStorageCandidate] {
        CloudStorageInspector.inspect(
            folder: folder.path, isLive: { live.contains(($0 as NSString).lastPathComponent) },
            isDataless: { path, flags in path.hasSuffix(".placeholder") || flags & UInt32(SF_DATALESS) != 0 }
        )
    }

    @Test func measuresAnInactiveLocalArchiveByProjectType() throws {
        let folder = try makeFolder()
        let archive = "iCloudDrive-iCloudDrive (Archive)"
        try write(folder, "\(archive)/Music/Song.band/Media/take1.aif", bytes: 3 * megabyte)
        try write(folder, "\(archive)/Music/Song.band/projectData", bytes: megabyte)
        try write(folder, "\(archive)/Notes.txt", bytes: megabyte)
        let found = try #require(inspect(folder).first)
        #expect(found.kind == .localArchive)
        #expect(found.localFiles == 3)
        #expect((found.localBytes ?? 0) >= Int64(5 * megabyte))
        let band = try #require(found.types.first)
        #expect(band.title == "GarageBand projects")
        #expect(band.count == 1)
        #expect(band.bytes >= Int64(4 * megabyte) && band.bytes < Int64(5 * megabyte))
        #expect(found.onlineOnlyFiles == 0)
        #expect(found.readOnlyFolders.isEmpty)
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(archive)/Notes.txt").path))
    }

    @Test func leavesALiveProviderUnlisted() throws {
        let folder = try makeFolder()
        try write(folder, "GoogleDrive-me@example.com/My Drive/big.mov", bytes: 2 * megabyte)
        let found = try #require(inspect(folder, live: ["GoogleDrive-me@example.com"]).first)
        #expect(found.kind == .liveProvider)
        #expect(found.localBytes == nil)
        #expect(found.localFiles == nil)
        #expect(found.types.isEmpty)
    }

    @Test func countsPlaceholdersWithoutTheirBytesOrEnteringThem() throws {
        let folder = try makeFolder()
        try write(folder, "Dropbox-old/kept.bin", bytes: megabyte)
        try write(folder, "Dropbox-old/movie.mov.placeholder", bytes: 2 * megabyte)
        // An online-only folder: what's inside must not be listed or counted.
        try write(folder, "Dropbox-old/Photos.placeholder/inside.jpg", bytes: 4 * megabyte)
        let found = try #require(inspect(folder).first)
        #expect(found.kind == .placeholders)
        #expect(found.onlineOnlyFiles == 2)
        #expect(found.localFiles == 1)
        #expect((found.localBytes ?? 0) < Int64(2 * megabyte))
        #expect(found.onlineOnlyBytes == Int64(2 * megabyte) + 96)
    }

    @Test func findsReadOnlyFoldersAndDescribesARemedyThatRestoresTheMode() throws {
        let folder = try makeFolder()
        try write(folder, "OneDrive-archive/Projects/a.bin", bytes: megabyte)
        let parent = folder.appending(path: "OneDrive-archive/Projects")
        #expect(chmod(parent.path, 0o500) == 0)
        defer { chmod(parent.path, 0o755) }
        let found = try #require(inspect(folder).first)
        #expect(found.readOnlyFolderCount == 1)
        let readOnly = try #require(found.readOnlyFolders.first)
        #expect(readOnly.path == parent.path)
        #expect(readOnly.ownedByYou)
        #expect(readOnly.remedy.contains("chmod u+w '\(parent.path)'"))
        #expect(readOnly.remedy.contains("chmod 500 '\(parent.path)'"))
        // Inspecting changes nothing.
        var info = stat()
        #expect(lstat(parent.path, &info) == 0 && info.st_mode & 0o7777 == 0o500)
        let listed = CLICloudStorageFolder(found)
        #expect(listed.readOnlyFolders?.first?.mode == "0500")
        #expect(CloudStorageInspector.remedy(path: "/x", mode: 0o500, ownedByYou: false).contains("leave it"))
    }

    @Test func countsAPFSSharedCopiesOnceAndSaysTheyreShared() throws {
        let folder = try makeFolder()
        try write(folder, "Box-archive/original.bin", bytes: 4 * megabyte)
        let original = folder.appending(path: "Box-archive/original.bin").path
        #expect(clonefile(original, folder.appending(path: "Box-archive/copy.bin").path, 0) == 0)
        // A clone outside the archive, so removing the archive's copy frees less.
        let outside = TestFolders.make("outside-clone")
        #expect(clonefile(original, outside.path, 0) == 0)
        #expect(link(original, folder.appending(path: "Box-archive/hardlink.bin").path) == 0)
        let found = try #require(inspect(folder).first)
        #expect(found.localFiles == 3)
        #expect((found.localBytes ?? 0) >= Int64(4 * megabyte) && (found.localBytes ?? 0) < Int64(5 * megabyte))
        #expect((found.sharedBytes ?? 0) >= Int64(4 * megabyte))
    }

    @Test func parsesTheCommandAndExplainsTheExclusion() throws {
        let parsed = try CLIArguments.parse(["cloud-storage", "--json"])
        #expect(parsed == .send(CLIRequest(action: .cloudStorage), json: true))
        #expect(throws: CLIUsageError.self) { try CLIArguments.parse(["cloud-storage", "--yes"]) }
        let storage = CLICloudStorage(folder: "/Users/me/Library/CloudStorage", inspectedAt: Date(), candidates: [])
        #expect(storage.exclusion.contains("skip ~/Library/CloudStorage"))
        #expect(storage.removal.contains("verified copy"))
        #expect(StorageCategory.other.explanation.contains("cloud drive folders"))
    }
}
