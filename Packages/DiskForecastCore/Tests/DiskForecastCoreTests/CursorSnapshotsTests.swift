@testable import DiskForecastCore
import Foundation
import Testing

struct CursorSnapshotsTests {
    let home: String
    let now = Date()
    let cursor = "Library/Application Support/Cursor/"

    init() throws {
        let base = TestFolders.make("DiskForecastCursor")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        home = Trasher.resolved(base.path)
    }

    private func write(_ relativePath: String, bytes: Int = 2_000_000, modified: Date? = nil) throws {
        let url = URL(filePath: home + "/" + relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(count: bytes).write(to: url)
        if let modified {
            try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
        }
    }

    private func items() async -> [String: CleanupItem] {
        let scan = await DiskScanner(options: .init(root: URL(filePath: home))).scan()
        let items = CleanupCatalog(home: home, now: now).items(from: scan)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
    }

    @Test func listsEachSnapshotApartFromCachesAndUserData() async throws {
        let older = now.addingTimeInterval(-10 * 86_400)
        try write(cursor + "snapshots/roots/my-app-cd8b6024/objects/pack/pack-1.pack", modified: older)
        try write(cursor + "snapshots/codebases/64835b94-1111-2222-3333-444455556666/staging/tmp.pack")
        try write(cursor + "snapshots/stores/plugins/objects/a.pack")
        // Beside the snapshots: a cache, settings, and chats, which this item doesn't touch.
        try write(cursor + "Local Storage/leveldb/000001.log", bytes: 10)
        try write(cursor + "Cache/Cache_Data/data_0")
        try write(cursor + "User/settings.json")
        try write(cursor + "User/globalStorage/state.vscdb")

        let items = await items()
        let item = try #require(items["cursor-snapshots"])
        let snapshots = home + "/" + cursor + "snapshots/"
        #expect(Set(item.entries.map(\.path)) == [
            snapshots + "roots/my-app-cd8b6024",
            snapshots + "codebases/64835b94-1111-2222-3333-444455556666",
            snapshots + "stores/plugins"
        ])
        let details = Dictionary(uniqueKeysWithValues: item.entries.map { ($0.name, $0.detail) })
        #expect(details["my-app"] == "Project snapshot · last changed 10 days ago")
        #expect(details["Codebase 64835b94"] == "Codebase snapshot · last changed today")
        #expect(details["Store plugins"] == "Snapshot store · last changed today")
        // The cache is still the cache rule's, and nothing else of Cursor's is listed.
        #expect(items["app-support-caches"]?.entries.map(\.path) == [home + "/" + cursor + "Cache"])
        let listed = items.values.flatMap(\.entries).map(\.path)
        #expect(!listed.contains { $0.contains("/User") })
    }

    @Test func explainsAnUnknownSnapshotFormatWhole() async throws {
        try write(cursor + "snapshots/shards/abc/blob")
        try write(cursor + "snapshots/manifest.bin")
        let item = try #require(await items()["cursor-snapshots"])
        let snapshots = home + "/" + cursor + "snapshots/"
        #expect(Set(item.entries.map(\.path)) == [snapshots + "shards", snapshots + "manifest.bin"])
        #expect(item.entries.allSatisfy { $0.detail?.hasPrefix("Unrecognized snapshot data") == true })
    }

    @Test func staysReviewOnly() async throws {
        try write(cursor + "snapshots/roots/my-app-cd8b6024/objects/pack/pack-1.pack")
        let items = await items()
        let item = try #require(items["cursor-snapshots"])
        #expect(item.group == .worthALook)
        #expect(item.action == .useApp(name: "Cursor", bundleID: "com.todesktop.230313mzl4w4u92"))
        // Neither by id nor by path can diskforecast trash move it.
        for target in ["cursor-snapshots", item.entries[0].path] {
            #expect(throws: CLIUsageError.self) {
                try CLITrashTargets.entries(for: [target], in: Array(items.values), home: home)
            }
        }
    }

    @Test func listsNothingWithoutASnapshotsFolder() async throws {
        try write(cursor + "User/globalStorage/state.vscdb")
        #expect(await items()["cursor-snapshots"] == nil)
    }

    @Test func namesSnapshotsByProjectWhereTheFolderSaysIt() {
        #expect(CleanupCatalog.snapshotName("sea-10449c74", kind: "roots") == "sea")
        #expect(CleanupCatalog.snapshotName("my-app-cd8b6024", kind: "roots") == "my-app")
        #expect(CleanupCatalog.snapshotName("my-app-final", kind: "roots") == "my-app-final")
        #expect(CleanupCatalog.snapshotName("-cd8b6024", kind: "roots") == "-cd8b6024")
        #expect(CleanupCatalog.snapshotName("64835b94-1111", kind: "codebases") == "Codebase 64835b94")
    }
}
