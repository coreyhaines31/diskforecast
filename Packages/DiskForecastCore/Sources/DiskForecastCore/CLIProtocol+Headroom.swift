import Foundation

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
