import Foundation

/// What one trash run moved, and where each thing landed in the Trash, kept on disk so a later
/// `diskforecast purge` can delete exactly that batch and nothing else in the Trash.
public struct TrashBatch: Codable, Equatable, Sendable {
    public struct Item: Codable, Equatable, Sendable {
        /// Where it was before it moved.
        public var originalPath: String
        /// Where it is in the Trash.
        public var trashPath: String
        public var bytes: Int64
        /// The trashed item's device and inode, read right after it moved, so a purge can tell it's
        /// still the same thing and not something else that took its name.
        public var device: Int64
        public var inode: UInt64

        public init(originalPath: String, trashPath: String, bytes: Int64, device: Int64, inode: UInt64) {
            self.originalPath = originalPath
            self.trashPath = trashPath
            self.bytes = bytes
            self.device = device
            self.inode = inode
        }
    }

    public var id: String
    public var created: Date
    /// The Trash folder the items went to.
    public var trashFolder: String
    public var items: [Item]

    public init(id: String, created: Date, trashFolder: String, items: [Item]) {
        self.id = id
        // Whole seconds, the precision the saved record keeps.
        self.created = Date(timeIntervalSince1970: created.timeIntervalSince1970.rounded(.down))
        self.trashFolder = trashFolder
        self.items = items
    }

    /// The batch a trash run made: everything it moved that landed in `trashFolder`. Nil when
    /// nothing did.
    public init?(report: Trasher.Report, trashFolder: String, created: Date = Date(), id: String? = nil) {
        let folder = Trasher.resolved(trashFolder)
        let items = report.moved.compactMap { path -> Item? in
            guard let trashed = report.inTrash[path], let identity = Self.identity(of: trashed),
                  Trasher.resolved((trashed as NSString).deletingLastPathComponent) == folder
            else { return nil }
            return Item(
                originalPath: path, trashPath: trashed, bytes: report.movedSizes[path] ?? 0,
                device: identity.device, inode: identity.inode
            )
        }
        guard !items.isEmpty else { return nil }
        self.init(id: id ?? Self.newID(at: created), created: created, trashFolder: folder, items: items)
    }

    public var bytes: Int64 { items.reduce(0) { $0 + $1.bytes } }

    /// "20261207-143012-3fa9c1": when it was made, and enough randomness that two runs in the same
    /// second don't collide.
    public static func newID(at date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let suffix = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(6).lowercased()
        return formatter.string(from: date) + "-" + suffix
    }

    /// Letters, digits, and dashes only, so an ID can't name a file outside the batch folder.
    public static func isValidID(_ id: String) -> Bool {
        !id.isEmpty && id.count <= 64 && id.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
    }

    static func identity(of path: String) -> (device: Int64, inode: UInt64)? {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        return (Int64(info.st_dev), UInt64(info.st_ino))
    }
}

/// Trash batches as JSON files in the app's own folder, one per batch, kept for 30 days.
public struct TrashBatchStore: Sendable {
    public static let keptDays = 30

    public let folder: URL

    public init(folder: URL) {
        self.folder = folder
    }

    /// Saves the batch, replacing an earlier copy, and forgets batches older than 30 days.
    public func save(_ batch: TrashBatch, now: Date = Date()) throws {
        guard TrashBatch.isValidID(batch.id) else { throw CocoaError(.fileWriteInvalidFileName) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try CLIProtocol.encoder().encode(batch).write(to: url(for: batch.id), options: .atomic)
        let cutoff = now.addingTimeInterval(-Double(Self.keptDays) * 86_400)
        for old in all() where old.created < cutoff {
            remove(old.id)
        }
    }

    public func load(_ id: String) -> TrashBatch? {
        guard TrashBatch.isValidID(id), let data = try? Data(contentsOf: url(for: id)) else { return nil }
        return try? CLIProtocol.decoder().decode(TrashBatch.self, from: data)
    }

    /// Forgets a batch. Only the record goes; nothing in the Trash is touched.
    public func remove(_ id: String) {
        guard TrashBatch.isValidID(id) else { return }
        try? FileManager.default.removeItem(at: url(for: id))
    }

    /// Every batch on record, oldest first.
    public func all() -> [TrashBatch] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return urls.filter { $0.pathExtension == "json" }
            .compactMap { load($0.deletingPathExtension().lastPathComponent) }
            .sorted { $0.created < $1.created }
    }

    private func url(for id: String) -> URL {
        folder.appending(path: id + ".json")
    }
}

/// Deleting one batch from the Trash for good: first a check of each item, then, when every item is
/// still exactly what the batch moved, the deletion. Nothing else in the Trash is touched.
public struct TrashPurge: Sendable {
    public enum Status: String, Codable, Sendable {
        /// Still in the Trash, unchanged, and nothing has it open.
        case ready
        /// A running program has it open, so it stays.
        case inUse
        /// Something else is at its place in the Trash now, or the place isn't in the Trash.
        case changed
        /// No longer in the Trash: put back, or the Trash was emptied.
        case missing
    }

    public struct Item: Sendable, Equatable {
        public let item: TrashBatch.Item
        public let status: Status
        public let reason: String?
    }

    public let batch: TrashBatch
    public let items: [Item]

    /// Checks each item of `batch` against the Trash folder it should be in.
    public init(batch: TrashBatch, trashFolder: String, openFiles: OpenFiles = .current()) {
        self.batch = batch
        let folder = Trasher.resolved(trashFolder)
        let sameFolder = Trasher.resolved(batch.trashFolder) == folder
        items = batch.items.map { item in
            let (status, reason) = Self.check(item, folder: folder, sameFolder: sameFolder, openFiles: openFiles)
            return Item(item: item, status: status, reason: reason)
        }
    }

    /// Whether the batch can be purged as recorded. Anything changed or missing stops all of it, so a
    /// purge never deletes a selection that's different from the one that was reviewed.
    public var isUnchanged: Bool {
        !items.contains { $0.status == .changed || $0.status == .missing }
    }

    /// What deleting the ready items should give back, from the sizes measured before they moved.
    public var estimatedBytes: Int64 {
        items.filter { $0.status == .ready }.reduce(0) { $0 + $1.item.bytes }
    }

    /// Deletes the ready items, checking each again right before it goes. `moved` lists the Trash
    /// paths deleted. Does nothing when the batch has changed.
    public func run(trashFolder: String, openFiles: OpenFiles = .current()) -> Trasher.Report {
        var report = Trasher.Report()
        report.deleted = true
        let fresh = TrashPurge(batch: batch, trashFolder: trashFolder, openFiles: openFiles)
        guard fresh.isUnchanged else {
            report.failed = fresh.items.filter { $0.status != .ready }
                .map { ($0.item.trashPath, $0.reason ?? "It changed.") }
            return report
        }
        for entry in fresh.items {
            guard entry.status == .ready else {
                report.failed.append((entry.item.trashPath, entry.reason ?? "It's in use."))
                continue
            }
            do {
                try Deleter.remove(entry.item.trashPath)
                report.moved.append(entry.item.trashPath)
                report.movedBytes += entry.item.bytes
                report.movedSizes[entry.item.trashPath] = entry.item.bytes
            } catch {
                report.failed.append((entry.item.trashPath, Self.reason(for: error)))
            }
        }
        return report
    }

    private static func check(
        _ item: TrashBatch.Item, folder: String, sameFolder: Bool, openFiles: OpenFiles
    ) -> (Status, String?) {
        let name = (item.trashPath as NSString).lastPathComponent
        // The item itself isn't resolved: a link in the Trash is deleted as a link, never followed.
        let parent = Trasher.resolved((item.trashPath as NSString).deletingLastPathComponent)
        guard sameFolder, parent == folder, !name.isEmpty, name != ".", name != ".." else {
            return (.changed, "It isn't in the Trash this batch went to, so it's left alone.")
        }
        guard let identity = TrashBatch.identity(of: item.trashPath) else {
            return (.missing, "It's no longer in the Trash. It may have been put back, or the Trash emptied.")
        }
        guard identity.device == item.device, identity.inode == item.inode else {
            return (.changed, "Something else is at this place in the Trash now, so it's left alone.")
        }
        if let user = openFiles.user(of: parent + "/" + name) {
            return (.inUse, "\(user) is still using it. Quit \(user), then try again.")
        }
        return (.ready, nil)
    }

    private static func reason(for error: Error) -> String {
        let error = error as NSError
        if error.domain == NSPOSIXErrorDomain, error.code == Int(EPERM) || error.code == Int(EACCES) {
            return "macOS didn't allow deleting it. Turn on Full Disk Access for \(Brand.name) in System "
                + "Settings › Privacy & Security, then try again."
        }
        return error.localizedDescription
    }
}
