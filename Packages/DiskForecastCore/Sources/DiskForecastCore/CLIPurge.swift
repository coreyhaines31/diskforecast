import Foundation

/// One thing a trash run moved: where it was, where it is in the Trash, and what it held.
public struct CLITrashedItem: Codable, Equatable, Sendable {
    public var path: String
    public var trashPath: String
    public var bytes: Int64

    public init(path: String, trashPath: String, bytes: Int64) {
        self.path = path
        self.trashPath = trashPath
        self.bytes = bytes
    }
}

/// Deleting one trash batch from the Trash for good, or a preview of it.
public struct CLIPurgeReport: Codable, Equatable, Sendable {
    /// False for a preview: nothing was deleted.
    public var confirmed: Bool
    public var batch: String
    /// When the batch was moved to the Trash.
    public var created: Date
    /// Every item in the batch and whether it can be deleted.
    public var items: [CLIPurgeItem]
    /// What deleting the ready items should give back, from the sizes measured before they moved.
    public var estimatedBytes: Int64
    /// The measured sizes of what was deleted. Zero for a preview.
    public var deletedBytes: Int64
    /// How much free space actually grew, measured before and after. Nil for a preview.
    public var measuredFreedBytes: Int64?
    public var freeBytesBefore: Int64?
    public var freeBytesAfter: Int64?
    public var failed: [CLITrashFailure]
    /// The purge measured: estimate, what stayed, what was deleted, the signed change in free space
    /// with when it was read, and what's still waiting in the Trash. Nil for a preview, and from
    /// apps older than this field.
    public var reclaim: CLIReclaimStep?
    /// `purge --target`: free space after the purge against the target. Filled in by the command.
    public var target: CLITargetProgress?

    public init(
        confirmed: Bool, batch: String, created: Date, items: [CLIPurgeItem], estimatedBytes: Int64,
        deletedBytes: Int64 = 0, measuredFreedBytes: Int64? = nil, freeBytesBefore: Int64? = nil,
        freeBytesAfter: Int64? = nil, failed: [CLITrashFailure] = []
    ) {
        self.confirmed = confirmed
        self.batch = batch
        self.created = created
        self.items = items
        self.estimatedBytes = estimatedBytes
        self.deletedBytes = deletedBytes
        self.measuredFreedBytes = measuredFreedBytes
        self.freeBytesBefore = freeBytesBefore
        self.freeBytesAfter = freeBytesAfter
        self.failed = failed
    }

    /// The preview of purging `purge`'s batch.
    public init(preview purge: TrashPurge) {
        self.init(
            confirmed: false, batch: purge.batch.id, created: purge.batch.created,
            items: purge.items.map(CLIPurgeItem.init), estimatedBytes: purge.estimatedBytes
        )
    }
}

public struct CLIPurgeItem: Codable, Equatable, Sendable {
    /// Where it was before it moved to the Trash.
    public var path: String
    public var trashPath: String
    public var bytes: Int64
    /// ready, inUse, changed, or missing. A changed or missing item stops the whole purge.
    public var status: String
    public var reason: String?

    public init(_ item: TrashPurge.Item) {
        path = item.item.originalPath
        trashPath = item.item.trashPath
        bytes = item.item.bytes
        status = item.status.rawValue
        reason = item.reason
    }
}
