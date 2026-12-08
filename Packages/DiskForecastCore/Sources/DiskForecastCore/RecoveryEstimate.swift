import Foundation

/// What deleting one selection would give back, as opposed to what the cleanup list attributes to
/// it. The list counts shared storage once across the whole scan, at the first link or clone it
/// meets; that's right for an inventory, but deleting a subset only frees storage nothing outside
/// the subset still uses. So each kind of sharing is worked out for this selection alone:
///
/// - A hard-linked file comes back only when every one of its links is in the selection.
/// - An APFS clone's private bytes come back; the blocks it shares with its clone family might not,
///   since APFS doesn't say which files still share them, so they're marked unknown.
/// - Anything a local snapshot still holds comes back only once that snapshot is gone.
///
/// Every file and every shared allocation is counted once, in exactly one part.
public struct RecoveryEstimate: Sendable, Equatable {
    /// One file in the selection, as read from disk.
    public struct File: Sendable, Equatable {
        public var path: String
        /// The file's inode; links to one file share it.
        public var fileID: UInt64
        public var linkCount: UInt32
        public var allocatedBytes: Int64
        /// The APFS clone family, when the file shares blocks with clones (`cloneReferences` > 1).
        public var cloneID: UInt64
        public var cloneReferences: UInt32
        /// What a clone doesn't share with its family. Nil when it couldn't be read.
        public var privateBytes: Int64?
        /// When the file was made; a snapshot taken after holds it. Nil when it isn't needed or known.
        public var created: Date?

        public init(
            path: String, fileID: UInt64, linkCount: UInt32 = 1, allocatedBytes: Int64, cloneID: UInt64 = 0,
            cloneReferences: UInt32 = 0, privateBytes: Int64? = nil, created: Date? = nil
        ) {
            self.path = path
            self.fileID = fileID
            self.linkCount = linkCount
            self.allocatedBytes = allocatedBytes
            self.cloneID = cloneID
            self.cloneReferences = cloneReferences
            self.privateBytes = privateBytes
            self.created = created
        }
    }

    /// Files, counting each hard-linked file once.
    public var files = 0
    /// Storage no other file shares: single-link files, and the private bytes of clones. Comes back.
    public var privateBytes: Int64 = 0
    /// Hard-linked files whose every link is in the selection, counted once. Comes back.
    public var linkedInsideBytes: Int64 = 0
    /// Hard-linked files with a link outside the selection, like a pnpm store's copy, or a link
    /// somewhere the scan doesn't reach. Stays, since that link still uses it.
    public var linkedOutsideBytes: Int64 = 0
    /// Blocks clones share with their clone family, counted once per family. Unknown: APFS doesn't
    /// say whether anything outside the selection still shares them.
    public var cloneSharedBytes: Int64 = 0
    /// What a local snapshot still holds. Comes back only once the snapshot is gone.
    public var snapshotHeldBytes: Int64 = 0
    /// Folders that couldn't be read, so nothing in them is counted: up to 50 of them, and how many.
    public var unreadable: [String] = []
    public var unreadableCount = 0
    /// False when reading stopped early, because it ran out of time or was cancelled. Then links
    /// not yet seen count as outside the selection, so `recoverableBytes` is still a floor.
    public var complete = true

    public init() {}

    /// What deleting the selection gives back as soon as it's deleted.
    public var recoverableBytes: Int64 { privateBytes + linkedInsideBytes }

    /// Whether every byte read is known to come back or to stay. When it isn't, `recoverableBytes`
    /// is the least that comes back.
    public var isExact: Bool { cloneSharedBytes == 0 && unreadableCount == 0 && complete }

    /// Works out the parts from the selection's files. `snapshots` are the dates of local
    /// snapshots: a file made before one is held by it. A path listed twice counts once.
    public init(files selected: [File], snapshots: [Date] = []) {
        var tally = RecoveryTally(snapshots: snapshots)
        var seen = Set<String>()
        for file in selected where seen.insert(file.path).inserted {
            tally.add(file)
        }
        self = tally.finish()
    }

    /// The selection without any path that sits inside another, so nothing is read twice.
    public static func outermost(_ paths: [String]) -> [String] {
        let trimmed = Set(paths.map { $0.count > 1 && $0.hasSuffix("/") ? String($0.dropLast()) : $0 })
        return trimmed.sorted().filter { path in
            !trimmed.contains { $0 != path && path.hasPrefix($0 == "/" ? "/" : $0 + "/") }
        }
    }

    /// Entries the cleanup list shows on their own that sit inside a selected folder, so they go
    /// with it even though the folder's listed size leaves them out. Why an estimate can be larger
    /// than the listed size of the selection.
    public static func carriedAlong(selected: [String], listed: [String]) -> [String] {
        let chosen = Set(selected)
        return listed.filter { path in
            !chosen.contains(path) && chosen.contains { path.hasPrefix($0 == "/" ? "/" : $0 + "/") }
        }
        .sorted()
    }

    /// Plain sentences for each part that isn't zero, for the command and the Cleanup window.
    public var explanation: [String] {
        var lines = ["About \(Bytes.format(recoverableBytes)) comes back once it's deleted from the Trash"
            + (isExact ? "." : ", at least.")]
        if linkedOutsideBytes > 0 {
            lines.append("\(Bytes.format(linkedOutsideBytes)) stays: those files are hard-linked from somewhere "
                + "outside this selection, like a package manager's store, which still uses them.")
        }
        if cloneSharedBytes > 0 {
            lines.append("\(Bytes.format(cloneSharedBytes)) is shared with APFS clones. It may or may not come "
                + "back: macOS doesn't say which other files still share it.")
        }
        if snapshotHeldBytes > 0 {
            lines.append("\(Bytes.format(snapshotHeldBytes)) is also held by local snapshots, and comes back "
                + "only once they're removed.")
        }
        if unreadableCount > 0 {
            lines.append("\(unreadableCount) folder\(unreadableCount == 1 ? "" : "s") couldn't be read, so "
                + "\(unreadableCount == 1 ? "it isn't" : "they aren't") counted.")
        }
        if !complete {
            lines.append("Reading stopped before the end, so this counts only what was read.")
        }
        return lines
    }
}

/// Adds up files one at a time, so a walk of a big selection never holds every file in memory.
/// Only hard-linked files wait until the end, by inode, to see whether all their links turned up.
struct RecoveryTally {
    private var estimate = RecoveryEstimate()
    private let newestSnapshot: Date?
    private var linked: [UInt64: (file: RecoveryEstimate.File, links: Int)] = [:]
    /// Clones of one family share blocks with each other, so the family's shared part is at least
    /// the largest any member reports, and is counted once.
    private var familyShared: [UInt64: Int64] = [:]

    init(snapshots: [Date]) {
        newestSnapshot = snapshots.max()
    }

    mutating func add(_ file: RecoveryEstimate.File) {
        guard file.linkCount > 1 else {
            estimate.files += 1
            count(file, linked: false)
            return
        }
        var kept = file
        kept.path = ""
        linked[file.fileID, default: (kept, 0)].links += 1
    }

    mutating func unreadable(_ path: String) {
        estimate.unreadableCount += 1
        if estimate.unreadable.count < 50 { estimate.unreadable.append(path) }
    }

    mutating func stopped() {
        estimate.complete = false
    }

    mutating func finish() -> RecoveryEstimate {
        for (file, links) in linked.values {
            estimate.files += 1
            if links < Int(file.linkCount) {
                estimate.linkedOutsideBytes += file.allocatedBytes
            } else {
                count(file, linked: true)
            }
        }
        linked = [:]
        estimate.cloneSharedBytes = familyShared.values.reduce(0, +)
        return estimate
    }

    private mutating func count(_ file: RecoveryEstimate.File, linked: Bool) {
        if let newestSnapshot, let created = file.created, created < newestSnapshot {
            estimate.snapshotHeldBytes += file.allocatedBytes
            return
        }
        var comesBack = file.allocatedBytes
        if file.cloneReferences > 1 {
            let own = min(max(file.privateBytes ?? 0, 0), file.allocatedBytes)
            familyShared[file.cloneID] = max(familyShared[file.cloneID] ?? 0, file.allocatedBytes - own)
            comesBack = own
        }
        if linked {
            estimate.linkedInsideBytes += comesBack
        } else {
            estimate.privateBytes += comesBack
        }
    }
}
