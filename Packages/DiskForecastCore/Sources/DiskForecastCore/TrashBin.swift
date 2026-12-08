import Foundation

/// The home folder's Trash: what's in it, and emptying it without Finder, which gives up on paths
/// that are too long and asks about each locked or busy item.
public struct TrashBin: Sendable {
    public let folder: String

    public init(home: String) {
        folder = Trasher.resolved(home) + "/.Trash"
    }

    /// Everything at the top of the Trash. Reading it needs Full Disk Access.
    public func contents() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder).map { folder + "/" + $0 }
    }

    /// One thing at the top of the Trash, with its device and inode, so emptying can tell it's still
    /// the thing that was confirmed and not something that took its name since.
    public struct Item: Sendable, Equatable {
        public let path: String
        public let device: Int64
        public let inode: UInt64
    }

    /// Exactly what's at the top of the Trash now. Reading it needs Full Disk Access.
    public func snapshot() throws -> [Item] {
        try contents().compactMap { path in
            TrashBatch.identity(of: path).map { Item(path: path, device: $0.device, inode: $0.inode) }
        }
    }

    /// Deletes everything in the Trash except what a running program still has open, which would
    /// keep using it. Returns what was deleted and what wasn't, and why.
    public func empty(openFiles: OpenFiles = .current()) throws -> Trasher.Report {
        empty(try snapshot(), openFiles: openFiles)
    }

    /// Deletes only `confirmed`, what the Trash held when someone agreed to empty it. Anything that
    /// arrived in the Trash since stays, and so does anything else now at a confirmed item's place.
    /// What's already gone is skipped.
    public func empty(_ confirmed: [Item], openFiles: OpenFiles = .current()) -> Trasher.Report {
        var report = Trasher.Report()
        report.deleted = true
        for item in confirmed {
            guard let identity = TrashBatch.identity(of: item.path) else { continue }
            guard identity.device == item.device, identity.inode == item.inode else {
                report.failed.append((item.path, "Something else is at this place in the Trash now, so it's left "
                    + "alone."))
                continue
            }
            if let user = openFiles.user(of: item.path) {
                report.failed.append((item.path, "\(user) is still using it. Quit \(user), then empty the Trash "
                    + "again."))
                continue
            }
            do {
                try Deleter.remove(item.path)
                report.moved.append(item.path)
            } catch {
                report.failed.append((item.path, error.localizedDescription))
            }
        }
        return report
    }
}
