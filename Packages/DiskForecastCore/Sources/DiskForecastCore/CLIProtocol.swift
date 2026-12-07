import Foundation

/// What the `diskforecast` command asks the running app for. Sent as JSON over a socket that
/// only the signed-in user can open, one request per connection.
public struct CLIRequest: Codable, Equatable, Sendable {
    public enum Action: String, Codable, Sendable {
        case status, changes, cleanup, scan, trash, undo, open, purge
    }

    public enum Window: String, Codable, Sendable, CaseIterable {
        case forecast, cleanup, systemData = "system-data", settings
    }

    public var action: Action
    /// `changes`: how many days back to compare with.
    public var days: Int?
    /// `trash`: cleanup item IDs or paths from the cleanup list.
    public var targets: [String]?
    /// `trash`: actually move them. Without it, trash only says what it would move.
    public var confirmed: Bool?
    /// `open`: which window to show.
    public var window: Window?
    /// `trash`: move only what no running program is using, and leave the rest without counting it
    /// as a failure. Nil from commands older than this field.
    public var inactiveOnly: Bool?
    /// `purge`: the trash batch to delete from the Trash for good. `confirmed` deletes it; without
    /// it, purge only says what it would delete.
    public var batch: String?

    public init(
        action: Action, days: Int? = nil, targets: [String]? = nil, confirmed: Bool? = nil, window: Window? = nil,
        inactiveOnly: Bool? = nil, batch: String? = nil
    ) {
        self.action = action
        self.days = days
        self.targets = targets
        self.confirmed = confirmed
        self.window = window
        self.inactiveOnly = inactiveOnly
        self.batch = batch
    }
}

/// The app's answer. Only the part the request asked for is filled in.
public struct CLIResponse: Codable, Equatable, Sendable {
    public var error: String?
    /// Things worth knowing, like a scan still running.
    public var notes: [String]
    public var status: CLIStatus?
    public var changes: CLIChanges?
    public var cleanup: [CLICleanupItem]?
    public var trash: CLITrashReport?
    public var undo: CLIUndoReport?
    /// `status --need`: filled in by the command itself, from `status`.
    public var headroom: CLIHeadroom?
    /// `purge`: what was, or would be, deleted from the Trash. Nil from apps older than this field.
    public var purge: CLIPurgeReport?

    public init(
        error: String? = nil, notes: [String] = [], status: CLIStatus? = nil, changes: CLIChanges? = nil,
        cleanup: [CLICleanupItem]? = nil, trash: CLITrashReport? = nil, undo: CLIUndoReport? = nil,
        headroom: CLIHeadroom? = nil, purge: CLIPurgeReport? = nil
    ) {
        self.error = error
        self.notes = notes
        self.status = status
        self.changes = changes
        self.cleanup = cleanup
        self.trash = trash
        self.undo = undo
        self.headroom = headroom
        self.purge = purge
    }
}

/// Whether there's room to write `neededBytes` and still keep `marginBytes` free, for an agent
/// to check before a large download, install, or build.
public struct CLIHeadroom: Codable, Equatable, Sendable {
    /// Where Disk Forecast starts warning about low space on most disks.
    public static let margin: Int64 = 20_000_000_000

    public var neededBytes: Int64
    public var freeBytes: Int64
    public var marginBytes: Int64
    public var hasRoom: Bool
    /// How much to clear first so there's room. Zero when there's room already.
    public var shortBytes: Int64
    public var safeToClearBytes: Int64

    public init(neededBytes: Int64, status: CLIStatus) {
        self.neededBytes = neededBytes
        freeBytes = status.freeBytes
        marginBytes = Self.margin
        shortBytes = max(0, neededBytes + Self.margin - status.freeBytes)
        hasRoom = shortBytes == 0
        safeToClearBytes = status.safeToClearBytes
    }
}

public struct CLIStatus: Codable, Equatable, Sendable {
    public var freeBytes: Int64
    public var capacityBytes: Int64
    /// Space macOS holds for caches and snapshots and gives back when it's needed.
    public var purgeableBytes: Int64
    /// learning, filling, steady, gaining, cleared (up mostly in one jump, so no pace), or swinging
    /// (up and down by gigabytes a day, so no pace).
    public var outlook: String
    /// Like "Full in ~41 days · using 3.5 GB a day".
    public var forecast: String
    public var daysUntilFull: Double?
    /// The typical daily change in free space lately. Negative when the disk is filling.
    public var bytesPerDay: Double?
    public var lowOnSpace: Bool
    public var scanning: Bool
    public var lastScan: Date?
    public var fullDiskAccess: Bool
    /// What the cleanup list's "Safe to clear" group adds up to.
    public var safeToClearBytes: Int64
    /// The least free space seen today. Nil before today's first reading, and from apps older than
    /// this field.
    public var lowestFreeBytesToday: Int64?
    /// What the Trash holds, as last measured. Nil when it couldn't be read, and from apps older
    /// than this field.
    public var trashBytes: Int64?

    public init(
        freeBytes: Int64, capacityBytes: Int64, purgeableBytes: Int64, outlook: String, forecast: String,
        daysUntilFull: Double?, bytesPerDay: Double?, lowOnSpace: Bool, scanning: Bool, lastScan: Date?,
        fullDiskAccess: Bool, safeToClearBytes: Int64, lowestFreeBytesToday: Int64? = nil,
        trashBytes: Int64? = nil
    ) {
        self.freeBytes = freeBytes
        self.capacityBytes = capacityBytes
        self.purgeableBytes = purgeableBytes
        self.outlook = outlook
        self.forecast = forecast
        self.daysUntilFull = daysUntilFull
        self.bytesPerDay = bytesPerDay
        self.lowOnSpace = lowOnSpace
        self.scanning = scanning
        self.lastScan = lastScan
        self.fullDiskAccess = fullDiskAccess
        self.safeToClearBytes = safeToClearBytes
        self.lowestFreeBytesToday = lowestFreeBytesToday
        self.trashBytes = trashBytes
    }

    /// Purgeable space, when there's enough of it that `df` and Finder's count would visibly differ.
    public var notablePurgeableBytes: Int64? {
        purgeableBytes >= 1_000_000_000 ? purgeableBytes : nil
    }

    /// "76 GB free of 995 GB (8% free), 4.2 GB of it purgeable".
    public var freeSpaceLine: String {
        let percent = capacityBytes > 0 ? Int((Double(freeBytes) / Double(capacityBytes) * 100).rounded()) : 0
        var line = "\(Bytes.format(freeBytes)) free of \(Bytes.format(capacityBytes)) (\(percent)% free)"
        if let purgeable = notablePurgeableBytes {
            line += ", \(Bytes.format(purgeable)) of it purgeable"
        }
        return line
    }

    /// Today's low, when it was far enough below free space now to mention: by a tenth of what's free
    /// now, and by 5 GB, or by a gigabyte when the low went under 20 GB, the point where space is low
    /// on any disk. The chart marks smaller dips; this is for the one-line status.
    public var notableLowToday: Int64? {
        guard let low = lowestFreeBytesToday else { return nil }
        let dip = freeBytes - low
        guard dip >= UsageHistory.notableDip, dip >= freeBytes / 10 else { return nil }
        return dip >= 5_000_000_000 || low < 20_000_000_000 ? low : nil
    }

    /// What the Trash holds, when space is low and emptying it would give back a gigabyte or more.
    /// It's the quickest space there is: nothing to pick, nothing to rebuild.
    public var notableTrashBytes: Int64? {
        guard lowOnSpace, let trashBytes, trashBytes >= 1_000_000_000 else { return nil }
        return trashBytes
    }
}

/// Which folders grew or shrank between two scans.
public struct CLIChanges: Codable, Equatable, Sendable {
    public var since: Date
    public var until: Date
    public var folders: [CLIFolderChange]
    /// Change in used space outside the home folder: System Data, other accounts, and apps.
    public var outsideHomeBytes: Int64
    /// Why free space moved much more than the home folder did, when it did. Nil otherwise, and from
    /// apps older than this field.
    public var freeSpaceGap: String?
    /// The folders that grew and shrank the most from scan to scan lately, when free space is
    /// swinging. Nil otherwise, and from apps older than this field.
    public var keepsChanging: CLIKeepsChanging?

    public init(
        since: Date, until: Date, folders: [CLIFolderChange], outsideHomeBytes: Int64, freeSpaceGap: String? = nil,
        keepsChanging: CLIKeepsChanging? = nil
    ) {
        self.since = since
        self.until = until
        self.folders = folders
        self.outsideHomeBytes = outsideHomeBytes
        self.freeSpaceGap = freeSpaceGap
        self.keepsChanging = keepsChanging
    }

    /// Every folder that changed by 500 MB or more, each with the folders inside it that did, and
    /// the ones where that much was measured for the first time.
    public init(from old: FolderSnapshot, to new: FolderSnapshot) {
        func changes(under parent: String) -> [CLIFolderChange] {
            FolderChanges.changes(from: old, to: new, under: parent).map { change in
                CLIFolderChange(
                    path: change.path, oldBytes: change.oldBytes, newBytes: change.newBytes,
                    firstMeasured: change.isFirstMeasured, firstMeasuredBytes: change.firstMeasuredBytes,
                    listedForFirstMeasured: change.listedForFirstMeasured,
                    children: change.hasChildren ? changes(under: change.path) : []
                )
            }
        }
        self.init(
            since: old.day, until: new.day, folders: changes(under: ""),
            outsideHomeBytes: FolderChanges.outsideHomeDelta(from: old, to: new),
            freeSpaceGap: FreeSpaceGap(from: old, to: new)?.explanation
        )
    }
}

/// What moved most between consecutive scans from `since` to `until`.
public struct CLIKeepsChanging: Codable, Equatable, Sendable {
    public var since: Date
    public var until: Date
    public var folders: [CLIFolderChurn]

    public init(since: Date, until: Date, folders: [CLIFolderChurn]) {
        self.since = since
        self.until = until
        self.folders = folders
    }
}

public struct CLIFolderChurn: Codable, Equatable, Sendable {
    /// Relative to the home folder.
    public var path: String
    /// Every change of 500 MB or more between consecutive scans, added up whichever way it went.
    public var movedBytes: Int64
    /// The same changes with their signs. Negative when it ended up smaller.
    public var netBytes: Int64
    /// The few folders inside this one that moved back and forth most. Nil when none did enough to
    /// list, and from apps older than this field.
    public var inside: [CLIFolderChurn]?

    public init(_ churn: FolderChurn) {
        path = churn.path
        movedBytes = churn.movedBytes
        netBytes = churn.netBytes
        inside = churn.inside.isEmpty ? nil : churn.inside.map(CLIFolderChurn.init)
    }

    public var churn: FolderChurn {
        FolderChurn(path: path, movedBytes: movedBytes, netBytes: netBytes, inside: (inside ?? []).map(\.churn))
    }
}

public struct CLIFolderChange: Codable, Equatable, Sendable {
    /// Relative to the home folder.
    public var path: String
    public var oldBytes: Int64
    public var newBytes: Int64
    /// The earlier scan couldn't measure this folder, so its size isn't growth.
    public var firstMeasured: Bool
    /// Bytes in folders inside this one that the earlier scan couldn't measure, left out of `delta`.
    public var firstMeasuredBytes: Int64
    /// Listed for what was measured for the first time, not for growing or shrinking.
    public var listedForFirstMeasured: Bool
    public var children: [CLIFolderChange]

    public var delta: Int64 { firstMeasured ? 0 : newBytes - oldBytes - firstMeasuredBytes }

    public init(
        path: String, oldBytes: Int64, newBytes: Int64, firstMeasured: Bool = false, firstMeasuredBytes: Int64 = 0,
        listedForFirstMeasured: Bool = false, children: [CLIFolderChange] = []
    ) {
        self.path = path
        self.oldBytes = oldBytes
        self.newBytes = newBytes
        self.firstMeasured = firstMeasured
        self.firstMeasuredBytes = firstMeasuredBytes
        self.listedForFirstMeasured = listedForFirstMeasured
        self.children = children
    }
}

public struct CLICleanupItem: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var explanation: String
    /// safeToClear or worthALook.
    public var group: String
    /// Nil when `diskforecast trash` can move it; otherwise the tool that reclaims it.
    public var tool: String?
    public var bytes: Int64
    public var entries: [CLICleanupEntry]

    public init(_ item: CleanupItem) {
        id = item.id
        title = item.title
        explanation = item.explanation
        group = item.group.rawValue
        switch item.action {
        case .trash: tool = nil
        case .useTool(let name), .useApp(let name, _): tool = name
        }
        bytes = item.bytes
        entries = item.entries.map {
            CLICleanupEntry(path: $0.path, bytes: $0.bytes, detail: $0.detail, pullRequest: $0.pullRequest?.rawValue)
        }
    }
}

public struct CLICleanupEntry: Codable, Equatable, Sendable {
    public var path: String
    public var bytes: Int64
    public var detail: String?
    /// A worktree branch's pull request: open, merged, closed, none, or unknown. Only present
    /// when pull request checks are on in Settings.
    public var pullRequest: String?
    /// What a running program is using in it, which a trash run leaves in place. Only present
    /// when something is.
    public var blocked: [CLIBlockedPath]?
    /// What can go without quitting anything. Only present when something in it is in use.
    public var eligibleBytes: Int64?
}

public struct CLITrashReport: Codable, Equatable, Sendable {
    /// False for a preview: nothing was moved.
    public var confirmed: Bool
    /// What was moved, or what would be.
    public var paths: [String]
    /// What was moved to the Trash, or would be. Moving doesn't free space; see `measuredFreedBytes`.
    public var bytes: Int64
    public var failed: [CLITrashFailure]
    /// The batch the moves were recorded as, for `diskforecast purge <batch>`. Like the three below, nil
    /// for a preview, when nothing moved, and from apps older than these fields.
    public var batch: String?
    public var items: [CLITrashedItem]?
    /// How much free space grew while moving, measured. Near zero: the Trash still holds it.
    public var measuredFreedBytes: Int64?
    /// True when a move failed because the disk had no room left, which even the Trash needs.
    public var diskFull: Bool?
    /// What can go without quitting anything, as checked when this ran. Nil from apps older than
    /// this field.
    public var eligible: [CLIEligiblePath]?
    public var eligibleBytes: Int64?
    /// What running programs are using, which stays where it is. Nil from apps older than this field.
    public var blocked: [CLIBlockedPath]?
    public var blockedBytes: Int64?
    /// Whether only what nothing is using was asked for. Then `paths` and `bytes` leave out what's
    /// blocked, and blocked paths aren't failures.
    public var inactiveOnly: Bool?
    /// Parts picked inside listed build folders, each beside its folder's full size. Nil when none were.
    public var selections: [CLISelection]?

    public init(
        confirmed: Bool, paths: [String], bytes: Int64, failed: [CLITrashFailure] = [], batch: String? = nil,
        items: [CLITrashedItem]? = nil, measuredFreedBytes: Int64? = nil, diskFull: Bool? = nil
    ) {
        self.confirmed = confirmed
        self.paths = paths
        self.bytes = bytes
        self.failed = failed
        self.batch = batch
        self.items = items
        self.measuredFreedBytes = measuredFreedBytes
        self.diskFull = diskFull
    }
}

/// What the last trash run put back where it was.
public struct CLIUndoReport: Codable, Equatable, Sendable {
    public var paths: [String]
    public var bytes: Int64
    public var failed: [CLITrashFailure]

    public init(paths: [String], bytes: Int64, failed: [CLITrashFailure] = []) {
        self.paths = paths
        self.bytes = bytes
        self.failed = failed
    }
}

public struct CLITrashFailure: Codable, Equatable, Sendable {
    public var path: String
    public var reason: String

    public init(path: String, reason: String) {
        self.path = path
        self.reason = reason
    }
}

public enum CLIProtocol {
    /// Where the app listens. Kept short enough for a socket path (104 bytes).
    public static var socketURL: URL {
        URL.applicationSupportDirectory.appending(path: Brand.supportFolderName + "/cli.sock")
    }

    public static let bundleIdentifier = "app.diskforecast.DiskForecast"

    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
