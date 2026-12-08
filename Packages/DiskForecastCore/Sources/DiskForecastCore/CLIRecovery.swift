import Foundation

/// What deleting a trash selection would give back, worked out for that selection alone. It sits
/// beside `bytes`, which is what the cleanup list attributes to the selection, and is a different
/// question: shared storage only comes back when nothing outside the selection still uses it.
public struct CLIRecoveryEstimate: Codable, Equatable, Sendable {
    /// What comes back once the selection is deleted from the Trash: private bytes plus hard-linked
    /// files whose every link is in the selection. A floor when `exact` is false.
    public var recoverableBytes: Int64
    /// Whether every byte read is known to come back or to stay.
    public var exact: Bool
    /// Storage nothing else shares, including APFS clones' private bytes.
    public var privateBytes: Int64
    /// Hard-linked files with every link in the selection, counted once.
    public var linkedInsideBytes: Int64
    /// Hard-linked files with a link outside the selection, which stay.
    public var linkedOutsideBytes: Int64
    /// Blocks shared with APFS clones, counted once per clone family. Unknown whether they come back.
    public var cloneSharedBytes: Int64
    /// Held by local snapshots too, so it comes back only once they're removed.
    public var snapshotHeldBytes: Int64
    /// Files read, each hard-linked file once.
    public var files: Int
    /// Folders that couldn't be read (up to 50) and how many there were.
    public var unreadable: [String]?
    public var unreadableCount: Int
    /// False when reading ran out of time; then only what was read is counted.
    public var complete: Bool
    /// Whether local snapshots could be listed. When false, `snapshotHeldBytes` is unknown, not zero.
    public var snapshotsChecked: Bool
    /// Entries listed under other items that sit inside the selection and go with it, which its
    /// listed `bytes` leaves out. Nil when there are none.
    public var carriedAlong: [String]?
    /// The same in plain sentences.
    public var explanation: [String]

    public init(_ estimate: RecoveryEstimate, snapshotsChecked: Bool, carriedAlong: [String] = []) {
        recoverableBytes = estimate.recoverableBytes
        exact = estimate.isExact && snapshotsChecked
        privateBytes = estimate.privateBytes
        linkedInsideBytes = estimate.linkedInsideBytes
        linkedOutsideBytes = estimate.linkedOutsideBytes
        cloneSharedBytes = estimate.cloneSharedBytes
        snapshotHeldBytes = estimate.snapshotHeldBytes
        files = estimate.files
        unreadable = estimate.unreadable.isEmpty ? nil : estimate.unreadable
        unreadableCount = estimate.unreadableCount
        complete = estimate.complete
        self.snapshotsChecked = snapshotsChecked
        self.carriedAlong = carriedAlong.isEmpty ? nil : carriedAlong
        explanation = estimate.explanation
            + (snapshotsChecked ? [] : ["Local snapshots couldn't be listed, so what they hold isn't known."])
            + (carriedAlong.isEmpty ? [] : [Self.carriedNote(carriedAlong)])
    }

    /// Says what goes with the selection that the list shows elsewhere.
    public static func carriedNote(_ paths: [String]) -> String {
        let named = paths.prefix(2).map { ($0 as NSString).lastPathComponent }.joined(separator: ", ")
        let more = paths.count > 2 ? " and \(paths.count - 2) more" : ""
        return "It includes what's inside the selection but listed under another item, like \(named)\(more), "
            + "which goes with it."
    }
}
