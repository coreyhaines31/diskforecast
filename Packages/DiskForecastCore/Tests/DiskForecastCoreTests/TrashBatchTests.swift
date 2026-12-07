@testable import DiskForecastCore
import Foundation
import Testing

struct TrashBatchTests {
    let home: URL
    let trash: URL

    init() throws {
        let base = TestFolders.make("DiskForecastBatch")
        let manager = FileManager.default
        try manager.createDirectory(at: base.appending(path: "home/.Trash"), withIntermediateDirectories: true)
        home = URL(filePath: Trasher.resolved(base.path + "/home"))
        trash = home.appending(path: ".Trash")
    }

    /// A trasher that moves into this test's own `.Trash`, never the user's.
    private var trasher: Trasher {
        let trash = trash
        return Trasher(home: home.path, agentScratch: "/nonexistent", userTemp: "/nonexistent") { source in
            let destination = trash.appending(path: source.lastPathComponent)
            try FileManager.default.moveItem(at: source, to: destination)
            return destination
        }
    }

    private func write(_ url: URL, bytes: Int) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(count: bytes).write(to: url)
    }

    /// Trashes two cache folders as one batch, with an unrelated item already in the Trash.
    private func trashBatch() throws -> TrashBatch {
        try write(home.appending(path: "Library/Caches/a/blob"), bytes: 10)
        try write(home.appending(path: "Library/Caches/b/blob"), bytes: 20)
        try write(trash.appending(path: "older-thing"), bytes: 5)
        let paths = ["a", "b"].map { home.path + "/Library/Caches/" + $0 }
        let report = trasher.trash(paths, sizes: [paths[0]: 10, paths[1]: 20], openFiles: OpenFiles(programs: []))
        return try #require(TrashBatch(report: report, trashFolder: trash.path))
    }

    private var exists: (String) -> Bool { { FileManager.default.fileExists(atPath: $0) } }

    @Test func recordsWhereEachThingLandedAndSurvivesALaterProcess() throws {
        let batch = try trashBatch()
        #expect(batch.items.map(\.originalPath) == ["a", "b"].map { home.path + "/Library/Caches/" + $0 })
        #expect(batch.items.map(\.trashPath) == ["a", "b"].map { trash.path + "/" + $0 })
        #expect(batch.bytes == 30)
        let store = TrashBatchStore(folder: TestFolders.make("Batches"))
        try store.save(batch)
        #expect(TrashBatchStore(folder: store.folder).load(batch.id) == batch)
    }

    @Test func purgesOnlyTheBatchAndLeavesTheRestOfTheTrash() throws {
        let batch = try trashBatch()
        let purge = TrashPurge(batch: batch, trashFolder: trash.path, openFiles: OpenFiles(programs: []))
        #expect(purge.isUnchanged)
        #expect(purge.estimatedBytes == 30)
        #expect(exists(trash.path + "/a"), "a preview deletes nothing")
        let report = purge.run(trashFolder: trash.path, openFiles: OpenFiles(programs: []))
        #expect(report.moved == [trash.path + "/a", trash.path + "/b"])
        #expect(report.movedBytes == 30)
        #expect(!exists(trash.path + "/a") && !exists(trash.path + "/b"))
        #expect(exists(trash.path + "/older-thing"))
    }

    @Test func refusesTheWholeBatchWhenAnItemWasReplaced() throws {
        let batch = try trashBatch()
        // Something else takes b's name in the Trash after the batch was recorded.
        try FileManager.default.removeItem(atPath: trash.path + "/b")
        try write(trash.appending(path: "b"), bytes: 20)
        let purge = TrashPurge(batch: batch, trashFolder: trash.path, openFiles: OpenFiles(programs: []))
        #expect(!purge.isUnchanged)
        #expect(purge.items.map(\.status) == [.ready, .changed])
        let report = purge.run(trashFolder: trash.path, openFiles: OpenFiles(programs: []))
        #expect(report.moved.isEmpty)
        #expect(exists(trash.path + "/a") && exists(trash.path + "/b"))
    }

    @Test func refusesWhenAnItemWasPutBackOrPointsOutsideTheTrash() throws {
        var batch = try trashBatch()
        try FileManager.default.moveItem(atPath: trash.path + "/a", toPath: home.path + "/Library/Caches/a")
        let putBack = TrashPurge(batch: batch, trashFolder: trash.path, openFiles: OpenFiles(programs: []))
        #expect(putBack.items.map(\.status) == [.missing, .ready])
        #expect(putBack.run(trashFolder: trash.path, openFiles: OpenFiles(programs: [])).moved.isEmpty)
        #expect(exists(home.path + "/Library/Caches/a") && exists(trash.path + "/b"))
        // A record edited to name something outside the Trash never reaches it.
        batch.items[0].trashPath = home.path + "/Library/Caches/a"
        let outside = TrashPurge(batch: batch, trashFolder: trash.path, openFiles: OpenFiles(programs: []))
        #expect(outside.items[0].status == .changed)
        #expect(outside.run(trashFolder: trash.path, openFiles: OpenFiles(programs: [])).moved.isEmpty)
        #expect(exists(home.path + "/Library/Caches/a"))
    }

    @Test func deletesALinkInTheTrashWithoutFollowingIt() throws {
        let target = home.appending(path: "Documents/keep.txt")
        try write(target, bytes: 3)
        let link = home.path + "/Library/Caches/link"
        let caches = home.path + "/Library/Caches"
        try FileManager.default.createDirectory(atPath: caches, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: link, withDestinationPath: target.path)
        let report = trasher.trash([link], openFiles: OpenFiles(programs: []))
        let batch = try #require(TrashBatch(report: report, trashFolder: trash.path))
        let purged = TrashPurge(batch: batch, trashFolder: trash.path, openFiles: OpenFiles(programs: []))
            .run(trashFolder: trash.path, openFiles: OpenFiles(programs: []))
        #expect(purged.moved == [trash.path + "/link"])
        #expect(exists(target.path))
    }

    @Test func leavesWhatARunningProgramHasOpen() throws {
        let batch = try trashBatch()
        let openFiles = OpenFiles(processes: [(name: "Example", paths: [trash.path + "/a/blob"])])
        let purge = TrashPurge(batch: batch, trashFolder: trash.path, openFiles: openFiles)
        #expect(purge.items.map(\.status) == [.inUse, .ready])
        #expect(purge.estimatedBytes == 20)
        let report = purge.run(trashFolder: trash.path, openFiles: openFiles)
        #expect(report.moved == [trash.path + "/b"])
        #expect(exists(trash.path + "/a"))
    }

    @Test func storeRefusesIDsThatNameOtherFilesAndForgetsOldBatches() throws {
        let store = TrashBatchStore(folder: TestFolders.make("Batches"))
        #expect(!TrashBatch.isValidID("../x") && !TrashBatch.isValidID("") && !TrashBatch.isValidID("a/b"))
        #expect(TrashBatch.isValidID(TrashBatch.newID(at: Date())))
        let item = TrashBatch.Item(originalPath: "/a", trashPath: "/t/a", bytes: 1, device: 1, inode: 1)
        let now = Date()
        let created = now.addingTimeInterval(-31 * 86_400)
        let old = TrashBatch(id: "old", created: created, trashFolder: "/t", items: [item])
        try store.save(old, now: old.created)
        try store.save(TrashBatch(id: "new", created: now, trashFolder: "/t", items: [item]), now: now)
        #expect(store.all().map(\.id) == ["new"])
        #expect(store.load("../new") == nil)
    }
}
