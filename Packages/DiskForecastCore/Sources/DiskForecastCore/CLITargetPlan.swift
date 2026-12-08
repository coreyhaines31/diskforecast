import Foundation

/// The free space someone wants to end up with, for `cleanup --target` and `purge --target`.
public struct CLIFreeSpaceTarget: Codable, Equatable, Sendable {
    /// Free space wanted once the plan has run.
    public var targetFreeBytes: Int64
    /// Room on top of the target for what keeps writing meanwhile. Nil for none.
    public var reserveBytes: Int64?
    /// What else the plan may choose besides regenerable output and dependencies: models, builds.
    public var include: [String]?

    public static let options: Set<String> = ["--target", "--reserve", "--include"]
    public static let includable = ["models", "builds"]

    public var neededFreeBytes: Int64 { targetFreeBytes + (reserveBytes ?? 0) }

    public init(targetFreeBytes: Int64, reserveBytes: Int64? = nil, include: [String]? = nil) {
        self.targetFreeBytes = targetFreeBytes
        self.reserveBytes = reserveBytes
        self.include = include
    }

    /// Reads --target, --reserve, and --include, or nil without any of them.
    public init?(options: [String: [String]], allowInclude: Bool = true) throws(CLIUsageError) {
        guard let target = options["--target"]?.last else {
            guard options["--reserve"] == nil, options["--include"] == nil else {
                throw CLIUsageError("--reserve and --include go with --target, like --target 100GB --reserve 10GB.")
            }
            return nil
        }
        guard let bytes = Bytes.parse(target) else {
            throw CLIUsageError("--target needs the free space you want, like --target 100GB.")
        }
        targetFreeBytes = bytes
        if let reserve = options["--reserve"]?.last {
            guard let bytes = Bytes.parse(reserve) else {
                throw CLIUsageError("--reserve needs a size, like --reserve 10GB.")
            }
            reserveBytes = bytes
        }
        let include = options["--include"].map { $0.flatMap { $0.split(separator: ",").map(String.init) } }
        if let include {
            guard allowInclude else { throw CLIUsageError("--include only goes with diskforecast cleanup --target.") }
            if let unknown = include.first(where: { !Self.includable.contains($0) }) {
                throw CLIUsageError("--include takes models or builds, not \(unknown).")
            }
        }
        self.include = include
    }

    /// "--target 100 GB --reserve 10 GB", to pass on to the next command.
    var arguments: String {
        "--target \(Self.size(targetFreeBytes))" + (reserveBytes.map { " --reserve \(Self.size($0))" } ?? "")
    }

    /// A size `Bytes.parse` reads back, in whole megabytes so nothing rounds away.
    private static func size(_ bytes: Int64) -> String {
        bytes.isMultiple(of: 1_000_000_000) ? "\(bytes / 1_000_000_000)GB" : "\((bytes + 999_999) / 1_000_000)MB"
    }
}

/// What getting a cleanup candidate back takes, and who decides whether it goes.
public enum CleanupDecision: String, Codable, Sendable {
    /// Build output, caches, and logs: made again on the next run or by a build.
    case regenerable
    /// Installed packages and package caches: downloaded and installed again.
    case dependency
    /// Downloadable models: downloaded again, often many gigabytes, when next used.
    case model
    /// Reclaimed with the tool's own command, never moved to the Trash.
    case toolManaged
    /// Reclaimed inside the app that keeps it.
    case appNative
    /// Recordings, documents, downloads, chats, databases, VMs, and work in progress: only you can decide.
    case userData

    static let modelItems: Set<String> = ["ollama", "lm-studio", "huggingface", "cotypist-models"]
    /// Build folders in projects worked on lately, which a plan chooses only with --include builds.
    static let optInBuildItems: Set<String> = ["quiet-builds", "active-builds"]

    public static func of(_ item: CleanupItem, _ entry: CleanupEntry) -> CleanupDecision {
        switch item.action {
        case .useTool: return .toolManaged
        case .useApp: return .appNative
        case .trash: break
        }
        if modelItems.contains(item.id) { return .model }
        // A finished worktree was checked for unique work, but whether it's done is still the user's call.
        let rebuilt = (item.group == .safeToClear && item.id != "finished-worktrees")
            || optInBuildItems.contains(item.id)
        guard rebuilt else { return .userData }
        return item.id == "package-caches" || entry.rebuildable?.restoreCost == .install ? .dependency : .regenerable
    }

    /// What getting it back costs, or how it's reclaimed instead.
    func cost(of item: CleanupItem, _ entry: CleanupEntry) -> String {
        switch self {
        case .regenerable: entry.rebuildable.map { "Build output: \($0.restoreCost.phrase)." }
            ?? "Made again on its own when it's needed."
        case .dependency: "Downloaded and installed again: the project's install step, or the tool's next run."
        case .model: "Downloaded again the next time the app uses it, which can take a while."
        case .toolManaged: "Reclaimed with its tool's own command: diskforecast reclaim \(item.id)"
        case .appNative: if case .useApp(let name, _) = item.action {
            "Removed inside \(name) itself."
        } else {
            "Removed inside its app."
        }
        case .userData: "Your own files. Only you can decide; review them in \(Brand.name)'s Cleanup window."
        }
    }
}

/// What removing a candidate should give back when something knows better than its size on the
/// list. Files it shares with ones that stay, like hard links into a package store, free nothing.
/// A selection-specific estimate (#340) can supply this.
public struct CleanupRecovery: Sendable, Equatable {
    public enum Basis: String, Sendable {
        /// Measured for this candidate.
        case measured
        /// It shares storage with files that stay, so `expectedBytes` is what it holds alone.
        case shared
    }

    public var expectedBytes: Int64
    public var basis: Basis

    public init(expectedBytes: Int64, basis: Basis) {
        self.expectedBytes = max(0, expectedBytes)
        self.basis = basis
    }
}

/// `cleanup --target`: an exact, reviewable selection from one snapshot of the cleanup list that's
/// expected to bring free space up to a target, and what's left for the user to decide. Nothing in
/// it runs on its own: each step is a command to run, and only purging a batch frees space.
public struct CLITargetPlan: Codable, Equatable, Sendable {
    public var target: CLIFreeSpaceTarget
    /// Free space read when the plan was made.
    public var freeBytes: Int64
    /// How much more free space the target and reserve need. Zero when they're met.
    public var shortfallBytes: Int64
    /// The cleanup list the selection is from. Candidate IDs stay the same from scan to scan.
    public var snapshot: String
    public var scannedAt: Date?
    /// The list is more than 12 hours old, or a scan is running: measure again before acting.
    public var stale: Bool
    /// Whether the selection is expected to cover the shortfall.
    public var reachable: Bool
    /// high (measured), medium (sizes from the list), or low (stale, or short of the target).
    public var confidence: String
    public var selected: [CLIPlanCandidate]
    /// The selection's sizes on the list, and what it's expected to give back.
    public var selectedBytes: Int64
    public var expectedBytes: Int64
    /// What would still be short after the selection, by the estimate.
    public var remainingShortfallBytes: Int64
    /// Candidates the plan looked at and left, with why: in use, overlapping, or shared.
    public var excluded: [CLIPlanExclusion]
    public var excludedOmitted: Int
    /// What's on the list in use by running programs, which the plan left.
    public var blockedBytes: Int64
    /// The rest of the list, by item, that the plan won't choose: each needs its own decision or command.
    public var decisions: [CLIPlanOption]
    /// What the Trash already holds. Emptying it is a separate decision and isn't counted.
    public var trashBytes: Int64?
    /// The commands that carry out the plan, in order. Nothing runs until they're run.
    public var commands: [String]
    public var notes: [String]
}

public struct CLIPlanCandidate: Codable, Equatable, Sendable {
    /// A candidate ID from `diskforecast cleanup`, which `diskforecast trash` takes.
    public var id: String
    public var item: String
    /// regenerable, dependency, or model.
    public var kind: String
    public var path: String
    /// Its size on the cleanup list.
    public var bytes: Int64
    /// What removing it is expected to give back.
    public var expectedBytes: Int64
    /// estimate (its size on the list), measured, or shared.
    public var recovery: String
    public var cost: String
}

public struct CLIPlanExclusion: Codable, Equatable, Sendable {
    public var id: String
    public var path: String
    public var bytes: Int64
    public var reason: String
    /// The program using it, when that's why.
    public var program: String?
}

public struct CLIPlanOption: Codable, Equatable, Sendable {
    public var item: String
    public var title: String
    public var kind: String
    public var candidates: Int
    public var bytes: Int64
    /// What getting it back costs, or how it's reclaimed.
    public var cost: String
    /// What the user would do to count it toward the target.
    public var howTo: String
}

/// `purge --target`: where free space stands against the target after a step ran.
public struct CLITargetProgress: Codable, Equatable, Sendable {
    public var target: CLIFreeSpaceTarget
    public var freeBytes: Int64
    public var remainingShortfallBytes: Int64
    public var met: Bool

    public init(target: CLIFreeSpaceTarget, freeBytes: Int64) {
        self.target = target
        self.freeBytes = freeBytes
        remainingShortfallBytes = max(0, target.neededFreeBytes - freeBytes)
        met = remainingShortfallBytes == 0
    }

    /// "Now 96 GB free: 14 GB short of 100 GB plus a 10 GB reserve."
    public var line: String {
        let wanted = Bytes.format(target.targetFreeBytes)
            + (target.reserveBytes.map { " plus a \(Bytes.format($0)) reserve" } ?? "")
        return met ? "Now \(Bytes.format(freeBytes)) free, which meets \(wanted)."
            : "Now \(Bytes.format(freeBytes)) free: \(Bytes.format(remainingShortfallBytes)) short of \(wanted)."
    }
}
