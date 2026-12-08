import Foundation

/// One cleanup step, measured on the volume: what it was expected to give back beside what free
/// space actually did, read before the first removal and after the last. The two differ because
/// moving to the Trash frees nothing, files can share storage with ones that stayed, a snapshot can
/// still hold them, macOS releases deleted space in the background, and other programs keep writing.
public struct CLIReclaimStep: Codable, Equatable, Sendable {
    public enum Phase: String, Codable, Sendable {
        /// Moved to the Trash. Nothing is freed until the Trash is emptied.
        case trash
        /// Deleted outright from the Cleanup window.
        case delete
        /// One trash batch deleted from the Trash for good.
        case purge
        /// The whole Trash emptied.
        case emptyTrash
    }

    public enum Measurement: String, Codable, Sendable {
        /// Free space had stopped moving, or had come back as expected, by the last reading.
        case settled
        /// Free space was still growing at the last reading: macOS was still releasing what was
        /// removed, so a later reading may show more.
        case settling
    }

    public var phase: Phase
    /// The sizes of what was picked, added up before anything moved.
    public var estimatedBytes: Int64
    /// What was picked but stayed where it was: in use by a running program, changed since it
    /// was checked, or failed to move.
    public var blockedBytes: Int64
    /// Moved to the Trash by this step. Still on disk until the Trash is emptied.
    public var trashedBytes: Int64
    /// Deleted for good by this step.
    public var removedBytes: Int64
    public var freeBytesBefore: Int64
    public var freeBytesAfter: Int64
    /// When free space was read, just before the first removal and after the last.
    public var measuredBefore: Date
    public var measuredAfter: Date
    /// `freeBytesAfter - freeBytesBefore`, with its sign. Negative when free space shrank, which
    /// happens when other programs write more than the step gave back. Never clamped.
    public var measuredChangeBytes: Int64
    /// Everything waiting in the Trash after this step, measured again just after it. Still takes
    /// space until the Trash is emptied. Nil when the Trash couldn't be read.
    public var pendingTrashBytes: Int64?
    public var measurement: Measurement
    /// Why the measured change and the estimate differ, in a sentence or two.
    public var explanation: String

    public init(
        phase: Phase, estimatedBytes: Int64, blockedBytes: Int64 = 0, trashedBytes: Int64 = 0,
        removedBytes: Int64 = 0, freeBytesBefore: Int64, freeBytesAfter: Int64, measuredBefore: Date,
        measuredAfter: Date, pendingTrashBytes: Int64? = nil, settled: Bool = true
    ) {
        self.phase = phase
        self.estimatedBytes = estimatedBytes
        self.blockedBytes = blockedBytes
        self.trashedBytes = trashedBytes
        self.removedBytes = removedBytes
        self.freeBytesBefore = freeBytesBefore
        self.freeBytesAfter = freeBytesAfter
        self.measuredBefore = measuredBefore
        self.measuredAfter = measuredAfter
        measuredChangeBytes = freeBytesAfter - freeBytesBefore
        self.pendingTrashBytes = pendingTrashBytes
        measurement = settled ? .settled : .settling
        explanation = Self.explain(
            change: measuredChangeBytes, trashed: trashedBytes, removed: removedBytes, settled: settled
        )
    }

    /// "Free space: 40 GB before, 52 GB after (+12 GB)." A line for a result, with the change signed.
    public var freeSpaceLine: String {
        "Free space: \(Bytes.format(freeBytesBefore)) before, \(Bytes.format(freeBytesAfter)) after "
            + "(\(Self.signed(measuredChangeBytes)))."
    }

    /// The measured lines for a result: free space before and after, what's waiting in the Trash,
    /// and why that differs from the estimate.
    public var lines: [String] {
        var lines = [freeSpaceLine]
        if let pendingTrashBytes {
            lines.append(pendingTrashBytes > 0
                ? "The Trash holds \(Bytes.format(pendingTrashBytes)), still taking space until it's emptied."
                : "The Trash is empty.")
        }
        lines.append(explanation)
        return lines
    }

    /// The lines for the app's result dialog: the estimate and what stayed, then the measured lines.
    public var dialogLines: [String] {
        var first = "Estimate: \(Bytes.format(estimatedBytes))"
        if trashedBytes > 0 { first += " · moved to the Trash: \(Bytes.format(trashedBytes))" }
        if removedBytes > 0 { first += " · deleted: \(Bytes.format(removedBytes))" }
        if blockedBytes > 0 { first += " · stayed: \(Bytes.format(blockedBytes))" }
        return [first + "."] + lines
    }

    /// "+12 GB", "−300 MB", "no change".
    public static func signed(_ bytes: Int64) -> String {
        if bytes == 0 { return "no change" }
        return (bytes > 0 ? "+" : "−") + Bytes.format(bytes == .min ? .max : abs(bytes))
    }

    static func explain(change: Int64, trashed: Int64, removed: Int64, settled: Bool) -> String {
        let noise = FreedSpace.smallestComparable
        var sentences: [String] = []
        if removed == 0 {
            if trashed > 0 {
                sentences.append("Moving to the Trash frees nothing yet: the \(Bytes.format(trashed)) moved still "
                    + "takes space until the Trash is emptied.")
            } else {
                sentences.append("Nothing was removed.")
            }
            if change >= noise {
                sentences.append("Free space grew by \(Bytes.format(change)) meanwhile, from something else.")
            }
        } else if change >= 0 {
            if removed < noise {
                sentences.append("At this size, other activity on the disk moves free space as much as the "
                    + "cleanup does.")
            } else if change * 10 >= removed * 9 {
                sentences.append("Free space grew by about what was removed.")
            } else if !settled {
                sentences.append("\(Bytes.format(change)) of the \(Bytes.format(removed)) removed is free so far. "
                    + "macOS was still releasing the rest at the last reading; diskforecast status reads it again.")
            } else {
                sentences.append("\(Bytes.format(change)) of the \(Bytes.format(removed)) removed is free again. The "
                    + "rest is shared with files that stayed or kept by a snapshot.")
            }
        }
        if change < 0 {
            sentences.append("Free space shrank by \(Bytes.format(-change)) while this ran: other programs wrote "
                + "more than \(removed > 0 ? "the cleanup gave back" : "was freed"), so this is the whole disk's "
                + "change, not a loss from the cleanup.")
            if removed > 0, !settled {
                sentences.append("macOS was also still releasing what was removed at the last reading.")
            }
        }
        return sentences.joined(separator: " ")
    }
}

extension CLIReclaimStep {
    /// A run that moved `entries` to the Trash, or deleted them when `report.deleted`: what was
    /// picked, what stayed, and what went, beside free space read before and after.
    public init(
        run report: Trasher.Report, of entries: [CleanupEntry], freeBefore: (bytes: Int64, at: Date),
        freeAfter: (bytes: Int64, at: Date), pendingTrashBytes: Int64?, settled: Bool = true
    ) {
        let moved = Set(report.moved)
        self.init(
            phase: report.deleted ? .delete : .trash, estimatedBytes: entries.reduce(0) { $0 + $1.bytes },
            blockedBytes: entries.filter { !moved.contains($0.path) }.reduce(0) { $0 + $1.bytes },
            trashedBytes: report.deleted ? 0 : report.movedBytes, removedBytes: report.deleted ? report.movedBytes : 0,
            freeBytesBefore: freeBefore.bytes, freeBytesAfter: freeAfter.bytes, measuredBefore: freeBefore.at,
            measuredAfter: freeAfter.at, pendingTrashBytes: pendingTrashBytes, settled: settled
        )
    }
}

/// Reading free space after a removal. APFS gives deleted space back in the background, so a
/// reading taken right away can fall short of what was removed.
public enum FreeSpaceSettling {
    /// Two readings closer than this mean free space has stopped moving.
    static let steady: Int64 = 50_000_000

    /// Reads free space, then again after each `pause`, up to `attempts` more times, while it's
    /// short of `expected` and still growing. Returns the last reading, and whether it had settled:
    /// come back as expected or stopped moving. A move to the Trash (`expected` zero) and a small
    /// deletion read once.
    public static func read(
        before: Int64, expected: Int64, attempts: Int = 6,
        isolation: isolated (any Actor)? = #isolation,
        read: () async -> Int64, pause: () async -> Void
    ) async -> (after: Int64, settled: Bool) {
        let cameBack = { (after: Int64) in (after - before) * 10 >= expected * 9 }
        var after = await read()
        guard expected >= FreedSpace.smallestComparable else { return (after, true) }
        for _ in 0..<attempts {
            if cameBack(after) { return (after, true) }
            await pause()
            let next = await read()
            let stopped = next - after < steady
            after = next
            if stopped { return (after, true) }
        }
        return (after, cameBack(after))
    }
}
