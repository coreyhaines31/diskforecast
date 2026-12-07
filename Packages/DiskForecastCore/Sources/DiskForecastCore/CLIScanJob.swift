import Foundation

/// One scan of the home folder, as the `diskforecast` command reports it, so a caller can tell a
/// scan that's making progress from one that's stuck, and pick up waiting where it left off.
public struct CLIScanJob: Codable, Equatable, Sendable {
    public enum Phase: String, Codable, Sendable {
        /// Walking the folders.
        case measuring
        /// Measured; putting the cleanup list together.
        case listing
        case done
        /// Stopped before it finished. Its partial result was dropped, so nothing it saw was saved.
        case cancelled
    }

    public var id: String
    public var phase: Phase
    /// Started by the app's own schedule, at background priority, rather than asked for.
    public var automatic: Bool
    public var startedAt: Date
    /// When the counts last went up, or the phase last changed.
    public var lastProgressAt: Date
    public var finishedAt: Date?
    /// From the start until it finished, or until this report.
    public var elapsedSeconds: Double
    public var files: Int
    public var bytes: Int64
    public var directories: Int
    /// Folders macOS guards with a permission prompt, still being measured on their own.
    public var pendingFolders: Int
    /// `scan`: true when this request joined a scan that was already running instead of starting one.
    public var attached: Bool?

    public init(id: String, automatic: Bool, startedAt: Date) {
        self.id = id
        phase = .measuring
        self.automatic = automatic
        self.startedAt = startedAt
        lastProgressAt = startedAt
        elapsedSeconds = 0
        files = 0
        bytes = 0
        directories = 0
        pendingFolders = 0
    }

    public var isRunning: Bool { phase == .measuring || phase == .listing }

    /// A short ID for a new job.
    public static func newID() -> String {
        String(UUID().uuidString.prefix(8)).lowercased()
    }

    /// Takes the scanner's latest counts. Only counts that moved count as progress.
    public mutating func record(files: Int, bytes: Int64, directories: Int, at date: Date) {
        guard isRunning else { return }
        if files != self.files || bytes != self.bytes || directories != self.directories {
            lastProgressAt = date
        }
        self.files = files
        self.bytes = bytes
        self.directories = directories
    }

    public mutating func enter(_ phase: Phase, at date: Date) {
        guard isRunning, phase != self.phase else { return }
        self.phase = phase
        lastProgressAt = date
        if !isRunning { finishedAt = date }
    }

    /// This job as of `now`, with its elapsed time filled in.
    public func reported(now: Date = Date(), pendingFolders: Int = 0) -> CLIScanJob {
        var job = self
        job.elapsedSeconds = max(0, ((finishedAt ?? now).timeIntervalSince(startedAt) * 10).rounded() / 10)
        job.pendingFolders = pendingFolders
        return job
    }
}

/// How old the measurements behind a response are, so a caller never mistakes an old cleanup
/// list for a fresh one.
public struct CLIFreshness: Codable, Equatable, Sendable {
    /// The app rescans about twice a day, so anything older than that is overdue.
    public static let staleAfter: TimeInterval = 12 * 3_600

    /// fresh, stale (older than 12 hours), or none (nothing measured yet).
    public var state: String
    /// When the last complete scan finished.
    public var measuredAt: Date?
    public var ageSeconds: Int?
    /// A newer scan is running, so this will be replaced when it finishes.
    public var scanning: Bool

    public init(measuredAt: Date?, scanning: Bool, now: Date = Date()) {
        self.measuredAt = measuredAt
        self.scanning = scanning
        guard let measuredAt else {
            state = "none"
            return
        }
        let age = max(0, now.timeIntervalSince(measuredAt))
        ageSeconds = Int(age)
        state = age > Self.staleAfter ? "stale" : "fresh"
    }

    public var isStale: Bool { state == "stale" }
}

/// One line of `diskforecast scan --jsonl`: progress while the scan runs, then the result.
public struct CLIScanEvent: Codable, Equatable, Sendable {
    /// progress or result.
    public var event: String
    public var scan: CLIScanJob?
    public var response: CLIResponse?

    public static func progress(_ job: CLIScanJob?) -> CLIScanEvent {
        CLIScanEvent(event: "progress", scan: job, response: nil)
    }

    public static func result(_ response: CLIResponse) -> CLIScanEvent {
        CLIScanEvent(event: "result", scan: response.scan, response: response)
    }
}

extension CLIResponse {
    /// Whether the scan this response describes is still going. Apps older than scan jobs only say
    /// whether one is running.
    public var scanIsRunning: Bool {
        guard error == nil else { return false }
        return scan?.isRunning ?? (status?.scanning == true)
    }
}

/// Deciding when a wait for a scan says something.
public enum ScanWait {
    /// Whether to report `job` again: when it's the first report, when the job or its phase
    /// changed, or once `interval` has passed since the last report.
    public static func shouldReport(
        _ job: CLIScanJob?, after last: CLIScanJob?, reportedAt: Date?, now: Date, interval: TimeInterval
    ) -> Bool {
        guard let reportedAt, let last, let job else { return true }
        if job.id != last.id || job.phase != last.phase { return true }
        return now.timeIntervalSince(reportedAt) >= interval
    }

    /// A note for a caller who asked to follow one scan and found another, or none.
    public static func note(following id: String, found job: CLIScanJob?) -> String? {
        guard let job else {
            return "Disk Forecast has no record of scan \(id), likely because it restarted. "
                + "This is its latest result."
        }
        guard job.id != id else { return nil }
        return job.isRunning
            ? "Scan \(id) was replaced by scan \(job.id), which is running now."
            : "Scan \(id) has been followed by scan \(job.id). This is its result."
    }

    /// Reads a wait like 90, 90s, 5m, or 1h, in seconds. Zero means don't wait at all.
    public static func seconds(_ text: String) -> TimeInterval? {
        let units: [Character: Double] = ["s": 1, "m": 60, "h": 3_600]
        var number = text.lowercased()
        var unit = 1.0
        if let last = number.last, let scale = units[last] {
            unit = scale
            number.removeLast()
        }
        guard let value = Double(number), value >= 0, value.isFinite else { return nil }
        let seconds = value * unit
        return seconds <= 86_400 ? seconds : nil
    }
}
