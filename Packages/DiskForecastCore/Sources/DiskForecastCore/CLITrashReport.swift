import Foundation

/// What `trash` moved to the Trash, or would.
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
    /// What deleting this selection would give back, beside `bytes`, which is what the cleanup list
    /// attributes to it. Only on a preview asked for with --estimate-recovery.
    public var recovery: CLIRecoveryEstimate?
    /// Free space read just before the first move and after the last, the same readings
    /// `measuredFreedBytes` compares. Nil for a preview, and from apps older than these fields.
    public var freeBytesBefore: Int64?
    public var freeBytesAfter: Int64?
    /// The run measured: estimate, what stayed, what moved, the signed change in free space with
    /// when it was read, and what's now waiting in the Trash. Nil for a preview, and from apps older
    /// than this field.
    public var reclaim: CLIReclaimStep?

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
