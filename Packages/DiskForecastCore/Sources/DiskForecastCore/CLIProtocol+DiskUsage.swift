import Foundation

/// `diskforecast usage`: the startup disk's used space, reconciled from the APFS container down. The
/// `categories` add up to `usedBytes` exactly; `notCounted` lists what's inside them but couldn't be
/// measured, or sits outside this disk, so it's never added a second time.
public struct CLIDiskUsage: Codable, Equatable, Sendable {
    /// The APFS container, like disk3.
    public var container: String
    public var capacityBytes: Int64
    public var freeBytes: Int64
    /// Capacity less free space: what the disk physically uses.
    public var usedBytes: Int64
    /// When the container and volume counts were read.
    public var readAt: Date
    /// What used space is made of, each with where its number came from. They add up to `usedBytes`.
    public var categories: [CLIUsageCategory]
    /// What `unexplained` and `categories` hold but no one measured: folders left out on purpose, folders
    /// that couldn't be read, and file systems mounted from elsewhere that aren't on this disk at all.
    public var notCounted: [CLIUsageCategory]
    /// The part of the Data volume nothing measured. Not junk: see `permissions`.
    public var unexplainedBytes: Int64
    /// Whether the app has Full Disk Access, which decides what its scan can read.
    public var fullDiskAccess: Bool
    /// Why the app's numbers and a shell's can differ, and why an administrator scan still falls short.
    public var permissions: String
    /// What to keep in mind reading this: readings taken at different times aren't an exact ledger.
    public var uncertainty: [String]

    public init(
        container: String, capacityBytes: Int64, freeBytes: Int64, usedBytes: Int64, readAt: Date,
        categories: [CLIUsageCategory], notCounted: [CLIUsageCategory], unexplainedBytes: Int64,
        fullDiskAccess: Bool, permissions: String, uncertainty: [String]
    ) {
        self.container = container
        self.capacityBytes = capacityBytes
        self.freeBytes = freeBytes
        self.usedBytes = usedBytes
        self.readAt = readAt
        self.categories = categories
        self.notCounted = notCounted
        self.unexplainedBytes = unexplainedBytes
        self.fullDiskAccess = fullDiskAccess
        self.permissions = permissions
        self.uncertainty = uncertainty
    }
}

public struct CLIUsageCategory: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        /// Folders the app measured, file by file, with clones and hard links counted once.
        case measured
        /// Another volume in the container, as APFS counts it.
        case volume
        /// The container's own bookkeeping, or a difference from reading the counts a moment apart.
        case overhead
        /// Measured more than once, or shared between separately measured folders. Negative, so the
        /// categories still add up.
        case overlap
        /// The rest of the Data volume.
        case unexplained
        /// Left out of the scan on purpose.
        case excluded
        /// Couldn't be read with the permissions the app has.
        case denied
        /// Mounted from another disk, a disk image, or the network. Its space is counted where it's stored.
        case mount
        /// Not measured for this answer, like folders outside home without `usage --outside`.
        case notMeasured
    }

    /// Stable, like home, applications, volume-preboot, or unexplained.
    public var id: String
    public var title: String
    public var kind: Kind
    /// Nil when it isn't known, like a folder that couldn't be read.
    public var bytes: Int64?
    /// The folders or volume it covers. At most a few, so the answer stays small.
    public var scope: [String]
    /// When its number was measured. Nil when there's no number.
    public var measuredAt: Date?
    /// Where the number came from: scan, apfs, or none.
    public var source: String
    /// What the reading could and couldn't see. Nil when permissions don't affect it.
    public var permission: String?
    /// How far to trust the number.
    public var uncertainty: String
    /// Folders that couldn't be read inside it, when some couldn't.
    public var deniedFolders: Int?

    public init(
        id: String, title: String, kind: Kind, bytes: Int64?, scope: [String], measuredAt: Date?, source: String,
        permission: String? = nil, uncertainty: String, deniedFolders: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.bytes = bytes
        self.scope = scope
        self.measuredAt = measuredAt
        self.source = source
        self.permission = permission
        self.uncertainty = uncertainty
        self.deniedFolders = deniedFolders
    }
}
