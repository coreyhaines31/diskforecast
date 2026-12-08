import Foundation

/// Timestamped readings from within a day, kept so a cleanup and a refill on the same day can
/// still be told apart afterwards. The daily snapshot keeps only the day's last scan; this keeps
/// the scans around large changes in free space, crossings of the critical-space floors, and the
/// cleanups Disk Forecast itself ran, each with the time it was measured. Routine scans in between
/// are coalesced into one, and the whole history is bounded by age, count, and size, so it can't
/// become another thing filling the disk. Only sizes, folder paths, and batch IDs are kept: never
/// file contents, and nothing leaves the Mac.
public struct ScanTimeline: Codable, Sendable, Equatable {
    public static let keptDays = 14
    public static let maxEvents = 120
    /// What the saved file may grow to. Past it, the oldest events lose their folder readings
    /// first, keeping their free-space reading, then the oldest events go.
    public static let maxBytes = 2_000_000
    /// A change in free space at least this big, since the last scan kept for its own sake, is
    /// kept rather than coalesced.
    public static let materialChange: Int64 = 2_000_000_000

    public private(set) var events: [TimelineEvent]

    public init(events: [TimelineEvent] = []) {
        self.events = events.sorted { $0.measuredAt < $1.measuredAt }
    }

    // MARK: Recording

    /// Records a finished scan. It's kept when it's the first of its day, follows a cleanup,
    /// crosses a critical-space floor, or free space moved by `materialChange` since the last scan
    /// kept for one of those reasons. Otherwise it replaces the routine scan before it, so a day
    /// of routine scans keeps only its latest. An incomplete routine scan never replaces a
    /// complete one.
    public mutating func recordScan(
        _ snapshot: FolderSnapshot, startedAt: Date, finishedAt: Date, measuredAt: Date, complete: Bool,
        calendar: Calendar = .current
    ) {
        var event = TimelineEvent(kind: .scan, reason: .routine, measuredAt: measuredAt, freeBytes: snapshot.freeBytes,
                                  calendar: calendar)
        event.scanStartedAt = startedAt
        event.scanFinishedAt = finishedAt
        event.complete = complete
        event.homeBytes = snapshot.homeBytes
        event.folders = snapshot.folders
        event.unmeasured = snapshot.unmeasured
        event.reason = reason(for: event)
        if event.reason == .routine, let last = events.last, last.kind == .scan, last.reason == .routine,
           last.day == event.day, last.measuredAt <= event.measuredAt {
            guard complete || last.complete == false else { return }
            events.removeLast()
        }
        insert(event)
    }

    /// Records a cleanup Disk Forecast ran: what it moved or deleted, and free space after it.
    public mutating func recordCleanup(
        _ cleanup: TimelineCleanup, freeBytes: Int64, at date: Date, calendar: Calendar = .current
    ) {
        var event = TimelineEvent(kind: .cleanup, reason: .cleanup, measuredAt: date, freeBytes: freeBytes,
                                  calendar: calendar)
        event.cleanup = cleanup
        insert(event)
    }

    /// Records a measured cleanup step: free space after it, at the time it was read. Only what
    /// the step deleted counts as freed; moving to the Trash frees nothing yet.
    public mutating func recordCleanup(
        _ step: CLIReclaimStep, source: String, batch: String? = nil, items: Int, calendar: Calendar = .current
    ) {
        let action: TimelineCleanup.Action = switch step.phase {
        case .trash: .trash
        case .delete: .delete
        case .purge: .purge
        case .emptyTrash: .emptyTrash
        }
        let cleanup = TimelineCleanup(
            source: source, action: action, batch: batch, items: items, bytes: step.trashedBytes + step.removedBytes,
            measuredFreedBytes: step.removedBytes > 0 ? max(0, step.measuredChangeBytes) : nil,
            freeBytesBefore: step.freeBytesBefore
        )
        recordCleanup(cleanup, freeBytes: step.freeBytesAfter, at: step.measuredAfter, calendar: calendar)
    }

    /// Records a free-space reading only when it crosses a critical-space floor, either way,
    /// compared with the latest event. Returns whether it recorded one, so callers know to save.
    @discardableResult
    public mutating func recordFreeSpace(_ freeBytes: Int64, at date: Date, calendar: Calendar = .current) -> Bool {
        guard let last = events.last,
              CriticalSpace.floor(under: last.freeBytes) != CriticalSpace.floor(under: freeBytes)
        else { return false }
        insert(TimelineEvent(kind: .freeSpace, reason: .critical, measuredAt: date, freeBytes: freeBytes,
                             calendar: calendar))
        return true
    }

    private func reason(for scan: TimelineEvent) -> TimelineEvent.Reason {
        guard let lastScan = events.last(where: { $0.kind == .scan }), lastScan.day == scan.day else { return .first }
        if let last = events.last, last.kind == .cleanup, last.measuredAt <= scan.measuredAt { return .afterCleanup }
        if let last = events.last,
           CriticalSpace.floor(under: last.freeBytes) != CriticalSpace.floor(under: scan.freeBytes) {
            return .critical
        }
        let anchor = events.last { $0.kind == .scan && $0.reason != .routine } ?? lastScan
        return abs(scan.freeBytes - anchor.freeBytes) >= Self.materialChange ? .materialChange : .routine
    }

    /// In time order, whatever the clock did, then bounded.
    private mutating func insert(_ event: TimelineEvent) {
        let index = events.firstIndex { $0.measuredAt > event.measuredAt } ?? events.endIndex
        events.insert(event, at: index)
        bound()
    }

    /// Age first, from the newest event so a clock set back doesn't age anything out; then count,
    /// dropping routine scans before the rest; then size, dropping the oldest folder readings
    /// before whole events.
    private mutating func bound() {
        if let newest = events.last?.measuredAt {
            let cutoff = newest.addingTimeInterval(-Double(Self.keptDays) * 86_400)
            events.removeAll { $0.measuredAt < cutoff }
        }
        while events.count > Self.maxEvents {
            events.remove(at: events.firstIndex { $0.reason == .routine } ?? 0)
        }
        let encoder = JSONEncoder.timeline
        var sizes = events.map { (try? encoder.encode($0).count) ?? 0 }
        while sizes.reduce(0, +) > Self.maxBytes, !events.isEmpty {
            if let index = events.firstIndex(where: { $0.folders != nil }), index < events.count - 1 {
                events[index].folders = nil
                events[index].unmeasured = nil
                events[index].foldersDropped = true
                sizes[index] = (try? encoder.encode(events[index]).count) ?? 0
            } else {
                events.removeFirst()
                sizes.removeFirst()
            }
        }
    }

    // MARK: Reading

    /// Every event that belongs to a calendar day, "2026-12-07", in the time zone it was measured in.
    public func events(on day: String) -> [TimelineEvent] {
        events.filter { $0.day == day }
    }

    /// The last scan with folder readings at or before `date`, and the first one after it: what a
    /// before-and-after comparison around a cleanup needs.
    public func scans(around date: Date) -> (before: TimelineEvent?, after: TimelineEvent?) {
        let scans = events.filter { $0.kind == .scan && $0.folders != nil }
        return (scans.last { $0.measuredAt <= date }, scans.first { $0.measuredAt > date })
    }

    /// How free space changed between two events, and how much of it cleanups Disk Forecast ran in
    /// between account for. The rest is unknown: something else filled or freed it.
    public func attribution(from start: TimelineEvent, to end: TimelineEvent) -> TimelineAttribution {
        let cleanups = events.filter {
            $0.kind == .cleanup && $0.measuredAt > start.measuredAt && $0.measuredAt <= end.measuredAt
        }
        let appOwned = cleanups.reduce(Int64(0)) { $0 + ($1.cleanup?.measuredFreedBytes ?? 0) }
        let change = end.freeBytes - start.freeBytes
        return TimelineAttribution(
            freeBytesChange: change, appOwnedBytes: appOwned, unknownBytes: change - appOwned,
            cleanups: cleanups.compactMap(\.cleanup)
        )
    }
}

/// One reading on the timeline.
public struct TimelineEvent: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable {
        /// A scan of the home folder, with its folder readings.
        case scan
        /// A cleanup Disk Forecast ran.
        case cleanup
        /// A free-space reading taken outside a scan, kept because it crossed a critical floor.
        case freeSpace
    }

    /// Why it was kept.
    public enum Reason: String, Codable, Sendable {
        case first, routine, materialChange, critical, afterCleanup, cleanup
    }

    public var kind: Kind
    public var reason: Reason
    /// When free space was read. The scan's own start and finish are separate.
    public var measuredAt: Date
    /// The calendar day it belongs to, "2026-12-07", in the time zone it was measured in, so a
    /// later change of time zone doesn't move it to another day.
    public var day: String
    public var timeZone: String
    /// Free space at `measuredAt`; the folder readings below belong with it.
    public var freeBytes: Int64
    public var scanStartedAt: Date?
    public var scanFinishedAt: Date?
    /// False when the scan missed folders while macOS waited for permission.
    public var complete: Bool?
    public var homeBytes: Int64?
    /// Folder sizes from the same scan, relative to the home folder, as in a daily snapshot.
    public var folders: [String: Int64]?
    public var unmeasured: [String]?
    /// True when the folder readings were dropped to keep the history small.
    public var foldersDropped: Bool?
    public var cleanup: TimelineCleanup?

    public init(kind: Kind, reason: Reason, measuredAt: Date, freeBytes: Int64, calendar: Calendar = .current) {
        self.kind = kind
        self.reason = reason
        self.measuredAt = measuredAt
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        day = formatter.string(from: measuredAt)
        timeZone = calendar.timeZone.identifier
        self.freeBytes = freeBytes
    }

    /// The folder readings as a snapshot, to compare with FolderChanges. Nil without them.
    public var snapshot: FolderSnapshot? {
        guard let folders, let homeBytes else { return nil }
        var snapshot = FolderSnapshot(
            day: measuredAt, homeBytes: homeBytes, freeBytes: freeBytes, folders: folders, unmeasured: unmeasured
        )
        snapshot.measuredAt = measuredAt
        return snapshot
    }
}

/// A cleanup Disk Forecast ran, as the timeline keeps it: counts and sizes, not paths.
public struct TimelineCleanup: Codable, Sendable, Equatable {
    public enum Action: String, Codable, Sendable { case trash, delete, purge, emptyTrash }

    /// "app" or "cli".
    public var source: String
    public var action: Action
    /// The trash batch it made or purged, whose own record lists the paths.
    public var batch: String?
    public var items: Int
    /// The sizes of what it moved or deleted, added up.
    public var bytes: Int64
    /// Free space it measurably gave back. Nil when it couldn't (moving to the Trash frees nothing).
    public var measuredFreedBytes: Int64?
    public var freeBytesBefore: Int64?

    public init(
        source: String, action: Action, batch: String? = nil, items: Int, bytes: Int64,
        measuredFreedBytes: Int64? = nil, freeBytesBefore: Int64? = nil
    ) {
        self.source = source
        self.action = action
        self.batch = batch
        self.items = items
        self.bytes = bytes
        self.measuredFreedBytes = measuredFreedBytes
        self.freeBytesBefore = freeBytesBefore
    }
}

public struct TimelineAttribution: Sendable, Equatable {
    /// Free space at the end minus at the start: positive when space came back.
    public var freeBytesChange: Int64
    /// What cleanups Disk Forecast ran in between measurably freed.
    public var appOwnedBytes: Int64
    /// The rest, which something else filled or freed.
    public var unknownBytes: Int64
    public var cleanups: [TimelineCleanup]
}

/// The timeline as one file in the app's own folder, rewritten whole on each change, so bounding
/// it compacts the file instead of deleting any.
public struct ScanTimelineStore: Sendable {
    public let file: URL

    public init(file: URL) {
        self.file = file
    }

    public func load() -> ScanTimeline {
        guard let data = try? Data(contentsOf: file),
              let timeline = try? JSONDecoder.timeline.decode(ScanTimeline.self, from: data)
        else { return ScanTimeline() }
        return timeline
    }

    /// Applies `change` to the saved timeline and saves it when it changed.
    public func update(_ change: (inout ScanTimeline) -> Void) {
        let before = load()
        var timeline = before
        change(&timeline)
        guard timeline != before else { return }
        let folder = file.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? JSONEncoder.timeline.encode(timeline).write(to: file, options: .atomic)
    }
}

private extension JSONEncoder {
    static var timeline: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var timeline: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
