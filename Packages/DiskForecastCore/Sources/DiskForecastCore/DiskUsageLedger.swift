import Foundation

/// One folder measured file by file, for the usage ledger.
public struct UsageMeasurement: Sendable, Equatable {
    public var id: String
    public var title: String
    public var path: String
    /// Allocated bytes, with clones and hard links inside the folder counted once.
    public var bytes: Int64
    public var measuredAt: Date
    public var fullDiskAccess: Bool
    public var deniedCount: Int
    public var deniedSamples: [String]
    /// Folders that took too long to open, usually waiting on a permission prompt.
    public var stalledPaths: [String]
    /// Folders the scan didn't enter: excluded ones, and mount points of other file systems.
    public var skippedPaths: [String]

    public init(
        id: String, title: String, path: String, bytes: Int64, measuredAt: Date, fullDiskAccess: Bool,
        deniedCount: Int = 0, deniedSamples: [String] = [], stalledPaths: [String] = [], skippedPaths: [String] = []
    ) {
        self.id = id
        self.title = title
        self.path = path
        self.bytes = bytes
        self.measuredAt = measuredAt
        self.fullDiskAccess = fullDiskAccess
        self.deniedCount = deniedCount
        self.deniedSamples = deniedSamples
        self.stalledPaths = stalledPaths
        self.skippedPaths = skippedPaths
    }

    public init(id: String, title: String, result: ScanResult, measuredAt: Date, fullDiskAccess: Bool) {
        self.init(
            id: id, title: title, path: result.tree.rootPath, bytes: result.tree.totalSize, measuredAt: measuredAt,
            fullDiskAccess: fullDiskAccess, deniedCount: result.deniedCount, deniedSamples: result.deniedSamples,
            stalledPaths: result.stalledPaths, skippedPaths: result.skippedPaths
        )
    }
}

/// Folders left out of the measurements on purpose, and why.
public struct UsageExclusion: Sendable, Equatable {
    public var id: String
    public var title: String
    public var paths: Set<String>
    public var reason: String

    public init(id: String, title: String, paths: Set<String>, reason: String) {
        self.id = id
        self.title = title
        self.paths = paths
        self.reason = reason
    }
}

/// Reconciles used space from the APFS container down: the other volumes as APFS counts them, then
/// the Data volume split into what was measured and the rest. Nothing is added twice: a folder
/// inside one already measured adds nothing, mounted file systems are listed but never added (their
/// space is counted where their disk image or backing file lives), and sizes are allocated bytes,
/// never a sparse file's logical length.
public enum DiskUsageLedger {
    /// How many paths one category lists, so the answer stays small.
    public static let scopeLimit = 8
    /// How many mounted file systems are listed.
    public static let mountLimit = 10

    /// Big places outside the home folder that `usage --outside` measures, with what to call them.
    public static let outsideRoots: [(path: String, title: String)] = [
        ("/Library", "Library for all accounts"),
        ("/opt/homebrew", "Homebrew"),
        ("/usr/local", "/usr/local"),
        ("/Users/Shared", "Shared folder"),
        ("/private/var", "System files in /private/var")
    ]

    public static let permissions = "Full Disk Access is granted to each app on its own. Disk Forecast's scan "
        + "reads what Disk Forecast was granted; a command like du run in Terminal reads what Terminal was granted, "
        + "so the two can measure different amounts. Running a scan as an administrator (sudo) doesn't get past "
        + "these privacy protections, and some system folders stay unreadable even then, so an administrator scan "
        + "can still leave space unexplained. Disk Forecast never asks for administrator access."

    public static func outsideID(_ path: String) -> String {
        "outside-" + path.dropFirst().replacingOccurrences(of: "/", with: "-").lowercased()
    }

    public static func reconcile(
        container: APFSContainer, readAt: Date, measurements: [UsageMeasurement], exclusions: [UsageExclusion] = [],
        notMeasured: [String] = [], mounts: [MountedFileSystem] = [], fullDiskAccess: Bool
    ) -> CLIDiskUsage {
        let data = container.dataVolume ?? container.volumes.max { $0.usedBytes < $1.usedBytes }
        let others = container.volumes.filter { $0.device != data?.device }
        let dataUsed = data?.usedBytes ?? 0
        let counted = distinct(measurements)
        var categories = counted.map { measured($0, readAt: readAt) }
        let measuredBytes = counted.reduce(0) { $0 + $1.bytes }
        if measuredBytes > dataUsed {
            categories.append(overlap(dataUsed - measuredBytes, readAt: readAt))
        }
        categories += others.sorted { $0.usedBytes > $1.usedBytes }.map { volume($0, readAt: readAt) }
        let overhead = container.usedBytes - dataUsed - others.reduce(0) { $0 + $1.usedBytes }
        if overhead != 0 { categories.append(overheadCategory(overhead, container: container, readAt: readAt)) }
        let unexplained = max(0, dataUsed - measuredBytes)
        categories.append(unexplainedCategory(unexplained, data: data, readAt: readAt, fullDiskAccess: fullDiskAccess))

        var notCounted = excluded(exclusions, skipped: Set(counted.flatMap(\.skippedPaths)))
        notCounted += denied(counted, fullDiskAccess: fullDiskAccess)
        if !notMeasured.isEmpty { notCounted.append(notMeasuredCategory(notMeasured)) }
        let mounted = mountCategories(mounts, container: container)
        notCounted += mounted.prefix(mountLimit)
        return CLIDiskUsage(
            container: container.reference, capacityBytes: container.capacityBytes, freeBytes: container.freeBytes,
            usedBytes: container.usedBytes, readAt: readAt, categories: categories, notCounted: notCounted,
            unexplainedBytes: unexplained, fullDiskAccess: fullDiskAccess, permissions: permissions,
            uncertainty: uncertainty(counted, readAt: readAt, overlaps: measuredBytes > dataUsed,
                                     extraMounts: max(0, mounted.count - mountLimit))
        )
    }

    /// Measurements with any inside an earlier, shallower one dropped, since it's already counted there.
    static func distinct(_ measurements: [UsageMeasurement]) -> [UsageMeasurement] {
        let ordered = measurements.enumerated().sorted { lhs, rhs in
            let left = lhs.element.path.split(separator: "/").count
            let right = rhs.element.path.split(separator: "/").count
            return left != right ? left < right : lhs.offset < rhs.offset
        }
        var kept: [UsageMeasurement] = []
        for (_, measurement) in ordered {
            let path = StorageBreakdown.normalized(measurement.path)
            guard !kept.contains(where: { StorageBreakdown.isInside(path, StorageBreakdown.normalized($0.path)) })
            else { continue }
            kept.append(measurement)
        }
        // Back in the order they were given.
        return measurements.filter { kept.contains($0) }
    }

    private static func age(_ date: Date, readAt: Date) -> String {
        let hours = Int(max(0, readAt.timeIntervalSince(date)) / 3_600)
        return hours < 1 ? "less than an hour" : hours == 1 ? "an hour" : "\(hours) hours"
    }

    private static func measured(_ measurement: UsageMeasurement, readAt: Date) -> CLIUsageCategory {
        let stale = readAt.timeIntervalSince(measurement.measuredAt) > CLIFreshness.staleAfter
        let when = "Measured \(age(measurement.measuredAt, readAt: readAt)) before the disk was read"
            + (stale ? ", so it may be well out of date." : "; files changed since aren't reflected.")
        return CLIUsageCategory(
            id: measurement.id, title: measurement.title, kind: .measured, bytes: measurement.bytes,
            scope: [measurement.path], measuredAt: measurement.measuredAt, source: "scan",
            permission: measurement.fullDiskAccess
                ? "Measured with Full Disk Access."
                : "Measured without Full Disk Access, so folders macOS guards were left out.",
            uncertainty: "Allocated bytes, with clones and hard links inside it counted once. " + when,
            deniedFolders: measurement.deniedCount > 0 ? measurement.deniedCount : nil
        )
    }

    private static func overlap(_ bytes: Int64, readAt: Date) -> CLIUsageCategory {
        CLIUsageCategory(
            id: "overlap", title: "Counted in more than one measured folder", kind: .overlap, bytes: bytes,
            scope: [], measuredAt: readAt, source: "scan",
            uncertainty: "The measured folders add up to more than the Data volume uses: they share clones or "
                + "hard links with each other, or files were removed after they were measured. Taken back off so "
                + "the total still matches the disk."
        )
    }

    private static func volume(_ volume: APFSContainer.Volume, readAt: Date) -> CLIUsageCategory {
        let role = volume.roles.first
        let note: String = switch role {
        case "System": "macOS itself, sealed and read-only."
        case "Preboot", "Recovery", "Update": "What macOS needs to start up, recover, and update."
        case "VM": "Swap and sleep image files. They grow and shrink with memory use."
        default: "Another volume sharing this disk's space."
        }
        return CLIUsageCategory(
            id: "volume-" + (role ?? volume.name).lowercased().replacingOccurrences(of: " ", with: "-"),
            title: role.map { "\($0) volume" } ?? "\(volume.name) volume", kind: .volume, bytes: volume.usedBytes,
            scope: [volume.device], measuredAt: readAt, source: "apfs",
            uncertainty: note + " As APFS counts it, snapshots included."
        )
    }

    private static func overheadCategory(_ bytes: Int64, container: APFSContainer, readAt: Date) -> CLIUsageCategory {
        CLIUsageCategory(
            id: "container-overhead", title: "Container bookkeeping", kind: .overhead, bytes: bytes,
            scope: [container.reference], measuredAt: readAt, source: "apfs",
            uncertainty: "The container's used space less what its volumes report: APFS's own metadata, plus any "
                + "change between reading the container and its volumes."
        )
    }

    private static func unexplainedCategory(
        _ bytes: Int64, data: APFSContainer.Volume?, readAt: Date, fullDiskAccess: Bool
    ) -> CLIUsageCategory {
        CLIUsageCategory(
            id: "unexplained", title: "Not explained by what was measured", kind: .unexplained, bytes: bytes,
            scope: data.map { [$0.device] } ?? [], measuredAt: readAt, source: "apfs",
            permission: fullDiskAccess
                ? nil : "Full Disk Access is off, so more of this could be explained with it on.",
            uncertainty: "The rest of the Data volume: other accounts, system folders, local Time Machine snapshots, "
                + "purgeable space, folders that couldn't be read or were left out, and anything measured after it "
                + "changed. It isn't a sign of junk."
        )
    }

    private static func excluded(_ exclusions: [UsageExclusion], skipped: Set<String>) -> [CLIUsageCategory] {
        exclusions.compactMap { exclusion in
            let paths = exclusion.paths.intersection(skipped).sorted()
            guard !paths.isEmpty else { return nil }
            return CLIUsageCategory(
                id: exclusion.id, title: exclusion.title, kind: .excluded, bytes: nil,
                scope: Array(paths.prefix(scopeLimit)), measuredAt: nil, source: "none",
                uncertainty: exclusion.reason + " Not measured, so what's stored here locally is part of the "
                    + "unexplained remainder." + (paths.count > scopeLimit ? " \(paths.count) folders in all." : "")
            )
        }
    }

    private static func denied(_ measurements: [UsageMeasurement], fullDiskAccess: Bool) -> [CLIUsageCategory] {
        let count = measurements.reduce(0) { $0 + $1.deniedCount }
        let stalled = measurements.flatMap(\.stalledPaths)
        guard count + stalled.count > 0 else { return [] }
        let samples = (measurements.flatMap(\.deniedSamples) + stalled).prefix(scopeLimit)
        return [CLIUsageCategory(
            id: "denied", title: "Folders that couldn't be read", kind: .denied, bytes: nil, scope: Array(samples),
            measuredAt: measurements.map(\.measuredAt).max(), source: "none",
            permission: fullDiskAccess
                ? "Read with Full Disk Access; macOS keeps these closed even so."
                : "Read without Full Disk Access. Turning it on for Disk Forecast opens most of these.",
            uncertainty: "Their size isn't known and is part of the unexplained remainder. Some never open to apps "
                + "or to administrators.",
            deniedFolders: count + stalled.count
        )]
    }

    private static func notMeasuredCategory(_ paths: [String]) -> CLIUsageCategory {
        CLIUsageCategory(
            id: "outside-home", title: "Outside your home folder, not measured", kind: .notMeasured, bytes: nil,
            scope: Array(paths.prefix(scopeLimit)), measuredAt: nil, source: "none",
            uncertainty: "Not measured for this answer, so what they hold is part of the unexplained remainder. "
                + "Measure them with: diskforecast usage --outside"
        )
    }

    /// File systems mounted from somewhere other than this container, which are never added: a disk
    /// image's or virtual machine's files are counted as the image file that holds them.
    static func mountCategories(_ mounts: [MountedFileSystem], container: APFSContainer) -> [CLIUsageCategory] {
        var seen: Set<String> = []
        return mounts
            .filter { !MountedFileSystem.synthetic.contains($0.type) && !container.contains(device: $0.device) }
            .sorted { $0.path < $1.path }
            .filter { seen.insert($0.path).inserted }
            .map { mount in
                CLIUsageCategory(
                    id: "mount:" + mount.path, title: "\(mount.path) (\(mount.type))", kind: .mount, bytes: nil,
                    scope: [mount.path], measuredAt: nil, source: "none",
                    uncertainty: "Mounted from \(mount.device). Its files are stored elsewhere: on another disk, or "
                        + "in a disk image or virtual machine file already counted where it's kept. Its own size "
                        + "isn't added, so nothing counts twice."
                )
            }
    }

    private static func uncertainty(
        _ measurements: [UsageMeasurement], readAt: Date, overlaps: Bool, extraMounts: Int
    ) -> [String] {
        var notes = ["The container and its volumes were read at one moment and folders were measured at others, "
            + "so this is a reconciliation, not an exact ledger. Files that changed in between move a little "
            + "between categories."]
        if let oldest = measurements.map(\.measuredAt).min(),
           readAt.timeIntervalSince(oldest) > CLIFreshness.staleAfter {
            notes.append("Some folders were measured over 12 hours ago. Measure again with: diskforecast scan --wait")
        }
        if measurements.isEmpty {
            notes.append("Nothing has been measured yet, so all of the Data volume is unexplained. "
                + "Measure with: diskforecast scan --wait")
        }
        if overlaps {
            notes.append("Measured folders share storage with each other, so their sizes add up to more than the "
                + "Data volume holds.")
        }
        if extraMounts > 0 { notes.append("\(extraMounts) more mounted file systems aren't listed.") }
        return notes
    }
}
