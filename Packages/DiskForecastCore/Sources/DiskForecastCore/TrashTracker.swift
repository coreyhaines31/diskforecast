import Foundation

/// What the Trash holds, and how sure that number is. Finder, the `trash` command, and other apps
/// change the Trash without telling Disk Forecast, so each change it notices marks the last
/// measurement out of date until it's measured again. Changes are waited out before measuring, so a
/// large move that touches the Trash many times is measured once, after it, not once per change.
public struct TrashTracker: Sendable, Equatable {
    public enum State: String, Codable, Sendable {
        /// Nothing measured yet.
        case notMeasured
        /// A measurement is running now.
        case measuring
        /// Measured, and nothing has changed in the Trash since.
        case measured
        /// The Trash changed since it was last measured, so the last size may be wrong.
        case changed
        /// The Trash couldn't be read, so there's no size. Never a confirmed zero.
        case unreadable
    }

    public enum Outcome: Sendable, Equatable {
        case bytes(Int64)
        case unreadable(reason: String)
    }

    /// How long changes must stop before measuring.
    public static let quiet: TimeInterval = 2
    /// The longest to wait while changes keep coming, so a Trash that keeps changing is still
    /// measured now and then.
    public static let longestWait: TimeInterval = 60

    /// The last size measured. Nil before one, and when the last measurement failed.
    public private(set) var bytes: Int64?
    /// When the last measurement, or the last failure, finished.
    public private(set) var measuredAt: Date?
    /// Why the last measurement failed. Nil when it worked.
    public private(set) var failure: String?
    public private(set) var measuring = false
    /// When the first change not yet in a measurement was noticed, and the latest.
    private var firstChange: Date?
    private var lastChange: Date?
    private var startedAt: Date?

    public init() {}

    public var state: State {
        if measuring { return .measuring }
        if failure != nil { return .unreadable }
        guard bytes != nil else { return .notMeasured }
        return firstChange == nil ? .measured : .changed
    }

    /// Measured, with no change noticed since. A measurement running to catch up doesn't count.
    public var isCurrent: Bool { bytes != nil && failure == nil && firstChange == nil }

    /// Only a current measurement of zero says the Trash is empty.
    public var isConfirmedEmpty: Bool { isCurrent && bytes == 0 }

    /// Something in the Trash changed at `now`.
    public mutating func noteChange(at now: Date) {
        if firstChange == nil { firstChange = now }
        lastChange = now
    }

    /// When to measure for the changes noticed so far: once they've been quiet for `quiet`, or
    /// `longestWait` after the first. Nil when nothing is waiting, or a measurement is running.
    public var dueAt: Date? {
        guard !measuring, let firstChange, let lastChange else { return nil }
        return min(lastChange.addingTimeInterval(Self.quiet), firstChange.addingTimeInterval(Self.longestWait))
    }

    /// Whether to measure now for someone looking at the Trash: when it has never been measured,
    /// failed, changed, or was measured longer ago than `freshFor`.
    public func needsMeasuring(now: Date, freshFor: TimeInterval) -> Bool {
        guard isCurrent, let measuredAt else { return true }
        return now.timeIntervalSince(measuredAt) > freshFor
    }

    /// Starts a measurement. False when one is already running, so two never run at once.
    public mutating func begin(at now: Date) -> Bool {
        guard !measuring else { return false }
        measuring = true
        startedAt = now
        return true
    }

    public mutating func finish(_ outcome: Outcome, at now: Date) {
        measuring = false
        measuredAt = now
        switch outcome {
        case .bytes(let measured):
            bytes = measured
            failure = nil
        case .unreadable(let reason):
            bytes = nil
            failure = reason
        }
        // A change noticed after the measurement started may have missed it, so it stays waiting.
        if let lastChange, let startedAt, lastChange >= startedAt {
            firstChange = startedAt
        } else {
            firstChange = nil
            lastChange = nil
        }
        startedAt = nil
    }

    /// Measures the Trash folder. A folder that can't be listed, or anything inside it that can't be
    /// read, makes it unreadable rather than a smaller or zero size.
    public static func measure(_ folder: String) async -> Outcome {
        do {
            _ = try FileManager.default.contentsOfDirectory(atPath: folder)
        } catch {
            return .unreadable(reason: "The Trash couldn't be read. Turn on Full Disk Access for \(Brand.name) "
                + "in System Settings › Privacy & Security.")
        }
        let result = await DiskScanner(options: .init(root: URL(filePath: folder))).scan()
        guard result.deniedSamples.isEmpty, result.stalledPaths.isEmpty else {
            return .unreadable(reason: "Some of what's in the Trash couldn't be read, so its size isn't known.")
        }
        return .bytes(result.tree.totalSize)
    }
}

/// How the Trash's size was measured, for `diskforecast status`.
public struct CLITrashMeasurement: Codable, Equatable, Sendable {
    /// notMeasured, measuring, measured, changed (since the last measurement), or unreadable.
    public var state: String
    /// The last size measured, which `changed` and `measuring` may have overtaken. Nil when there's none.
    public var lastMeasuredBytes: Int64?
    public var measuredAt: Date?
    public var ageSeconds: Int?
    /// Why it couldn't be read.
    public var reason: String?

    public init(_ tracker: TrashTracker, now: Date = Date()) {
        state = tracker.state.rawValue
        lastMeasuredBytes = tracker.bytes
        measuredAt = tracker.measuredAt
        ageSeconds = tracker.measuredAt.map { Int(max(0, now.timeIntervalSince($0))) }
        reason = tracker.failure
    }
}
