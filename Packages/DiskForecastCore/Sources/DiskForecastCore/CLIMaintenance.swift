import Foundation

/// How a cleanup item is reclaimed, in a form an agent can act on without reading the app's source:
/// what kind of action it is, what has to be in place first, a read-only command that shows what's
/// there, and the one safe operation, with its scope and consequences. Commands are argument lists,
/// meant to be run directly, never pasted into a shell. Nothing here runs anything.
public struct CLIMaintenance: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        /// `diskforecast trash` moves the entries to the Trash.
        case trash
        /// The tool that owns the data reclaims it with its own command.
        case toolCommand
        /// Reclaimed inside an app, where the person picks what goes.
        case openApp
    }

    public var kind: Kind
    public var tool: String?
    public var app: String?
    public var bundleID: String?
    public var prerequisites: [CLIPrerequisite]
    /// A read-only command that shows what's there or where. Nil when there's none worth running.
    public var inspect: [String]?
    /// The safe operation. Nil when there's nothing safe to run, so the person decides.
    public var operation: CLIOperation?
    public var reclaim: CLIReclaimEstimate

    public init(
        kind: Kind, tool: String? = nil, app: String? = nil, bundleID: String? = nil,
        prerequisites: [CLIPrerequisite] = [], inspect: [String]? = nil, operation: CLIOperation? = nil,
        reclaim: CLIReclaimEstimate
    ) {
        self.kind = kind
        self.tool = tool
        self.app = app
        self.bundleID = bundleID
        self.prerequisites = prerequisites
        self.inspect = inspect
        self.operation = operation
        self.reclaim = reclaim
    }

    /// The guidance for `item`, with every prerequisite `unknown` until the app checks it.
    public init(_ item: CleanupItem) {
        switch item.action {
        case .trash:
            self.init(
                kind: .trash,
                inspect: ["diskforecast", "trash", item.id],
                operation: CLIOperation(
                    argv: ["diskforecast", "trash", item.id, "--yes"], effect: .trash,
                    scope: "The \(item.entries.count == 1 ? "entry" : "\(item.entries.count) entries") listed under "
                        + "this item, each checked again before it moves.",
                    consequences: "Moves them to the Trash. diskforecast undo puts them back. The space comes back "
                        + "when the Trash is emptied, which only the person does.",
                    reversible: true
                ),
                reclaim: .eligible(item.bytes, note: "Comes back once the Trash is emptied. Files that share storage "
                    + "with others, like clones and hard links, can free less.")
            )
        case .useApp(let name, let bundleID):
            self.init(
                kind: .openApp, app: name, bundleID: bundleID,
                prerequisites: [CLIPrerequisite(kind: .app, name: name, detail: "\(name) is installed.")],
                operation: CLIOperation(
                    argv: ["/usr/bin/open", "-b", bundleID], effect: .open,
                    scope: "Opens \(name). The person chooses what to remove there.",
                    consequences: "Nothing is removed until it's deleted in \(name) itself.", reversible: true
                ),
                reclaim: .unknown(item.bytes, note: "Depends on what's deleted in \(name).")
            )
        case .useTool(let tool):
            if tool == "docker" {
                self = Self.docker(bytes: item.bytes)
            } else if tool == "simctl" {
                self = Self.simulators(bytes: item.bytes)
            } else if tool == "prisma" {
                self = Self.prismaDev(bytes: item.bytes)
            } else if let cache = ToolCache.all.first(where: { $0.id == item.id }) {
                self = Self.toolCache(cache, id: item.id, bytes: item.bytes)
            } else {
                self.init(
                    kind: .toolCommand, tool: tool,
                    prerequisites: [CLIPrerequisite(kind: .executable, name: tool, detail: "\(tool) is installed.")],
                    reclaim: .unknown(item.bytes, note: "Use \(tool)'s own cleanup. Its size isn't an estimate.")
                )
            }
        }
    }

    private static func toolCache(_ cache: ToolCache, id: String, bytes: Int64) -> CLIMaintenance {
        CLIMaintenance(
            kind: .toolCommand, tool: cache.tool,
            prerequisites: [
                CLIPrerequisite(kind: .executable, name: cache.tool, detail: "\(cache.tool) is installed.")
            ],
            inspect: [cache.tool] + cache.pathArguments,
            operation: CLIOperation(
                argv: [cache.tool] + cache.cleanArguments, runWith: ["diskforecast", "reclaim", id, "--yes"],
                effect: cache.kind == .prune ? .prune : .clear, scope: "The \(cache.name) only.",
                consequences: cache.confirmation, reversible: false
            ),
            reclaim: cache.kind == .prune
                ? .unknown(bytes, note: "A prune removes only what nothing uses, so it can free far less than the "
                    + "\(cache.name)'s size.")
                : .eligible(bytes, note: "Clearing removes all of it. The next install or build fetches it again.")
        )
    }

    private static func docker(bytes: Int64) -> CLIMaintenance {
        CLIMaintenance(
            kind: .toolCommand, tool: "docker",
            prerequisites: [
                CLIPrerequisite(kind: .executable, name: "docker", detail: "The docker command is installed."),
                CLIPrerequisite(kind: .daemon, name: "Docker", detail: "Docker is already running. Disk Forecast "
                    + "never starts it: start Docker yourself to inspect or prune.")
            ],
            inspect: ["docker", "system", "df"],
            operation: CLIOperation(
                argv: ["docker", "system", "prune", "-f"], runWith: ["diskforecast", "reclaim", "docker", "--yes"],
                effect: .prune,
                scope: "Docker's unused data: stopped containers, unused networks, dangling images, and build cache.",
                consequences: "Running containers, volumes, and tagged images stay. Never delete the disk image "
                    + "file itself: it holds your volumes.",
                reversible: false
            ),
            reclaim: .unknown(bytes, note: "The disk image holds everything Docker stores, so its size isn't an "
                + "estimate. docker system df shows what's reclaimable while Docker is running, and the disk image "
                + "can take a while to shrink after a prune.")
        )
    }

    /// Marks the prerequisite named `name` as found or not.
    public mutating func check(_ name: String, met: Bool, path: String? = nil, detail: String? = nil) {
        guard let index = prerequisites.firstIndex(where: { $0.name == name }) else { return }
        prerequisites[index].state = met ? .met : .missing
        prerequisites[index].path = path
        if let detail { prerequisites[index].detail = detail }
    }

    /// The prerequisites known to be missing.
    public var missing: [CLIPrerequisite] { prerequisites.filter { $0.state == .missing } }
}

/// Something that has to be in place before the operation can run.
public struct CLIPrerequisite: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case executable, daemon, app }
    public enum State: String, Codable, Sendable { case met, missing, unknown }

    public var kind: Kind
    public var name: String
    public var state: State
    /// Where an executable or app was found.
    public var path: String?
    /// What's needed, or why it's missing.
    public var detail: String

    public init(kind: Kind, name: String, state: State = .unknown, path: String? = nil, detail: String) {
        self.kind = kind
        self.name = name
        self.state = state
        self.path = path
        self.detail = detail
    }
}

public struct CLIOperation: Codable, Equatable, Sendable {
    public enum Effect: String, Codable, Sendable {
        /// Moves entries to the Trash.
        case trash
        /// Removes only what nothing uses.
        case prune
        /// Removes everything; it's fetched or built again when needed.
        case clear
        /// Opens an app and removes nothing.
        case open
    }

    /// The command, as an argument list for running directly, without a shell. `argv[0]` is a program
    /// name to find on the PATH unless it's an absolute path.
    public var argv: [String]
    /// The `diskforecast` command that runs `argv` itself and measures what came back. Nil when there's
    /// none.
    public var runWith: [String]?
    public var effect: Effect
    public var scope: String
    public var consequences: String
    /// Whether what it removes can be put back.
    public var reversible: Bool
    /// Always true: show the person the command and ask before running it.
    public var needsConfirmation: Bool

    public init(
        argv: [String], runWith: [String]? = nil, effect: Effect, scope: String, consequences: String,
        reversible: Bool
    ) {
        self.argv = argv
        self.runWith = runWith
        self.effect = effect
        self.scope = scope
        self.consequences = consequences
        self.reversible = reversible
        needsConfirmation = true
    }
}

/// How much running the operation is expected to give back, kept apart from how big the item is.
public struct CLIReclaimEstimate: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        /// `estimatedBytes` is about what the operation frees.
        case eligible
        /// No estimate. `logicalBytes` is not one.
        case unknown
    }

    /// What the item takes up on disk, as measured.
    public var logicalBytes: Int64
    public var estimate: Kind
    public var estimatedBytes: Int64?
    public var note: String

    public static func eligible(_ bytes: Int64, of logical: Int64? = nil, note: String) -> CLIReclaimEstimate {
        CLIReclaimEstimate(logicalBytes: logical ?? bytes, estimate: .eligible, estimatedBytes: bytes, note: note)
    }

    public static func unknown(_ logical: Int64, note: String) -> CLIReclaimEstimate {
        CLIReclaimEstimate(logicalBytes: logical, estimate: .unknown, estimatedBytes: nil, note: note)
    }
}

/// What `diskforecast reclaim` did, or would do.
public struct CLIReclaimReport: Codable, Equatable, Sendable {
    public var id: String
    /// False for a preview: nothing ran.
    public var confirmed: Bool
    public var maintenance: CLIMaintenance
    /// The program that ran, or would run, found on this Mac.
    public var executable: String?
    public var exitStatus: Int32?
    /// The end of what the command printed.
    public var output: String?
    public var freeBytesBefore: Int64?
    public var freeBytesAfter: Int64?
    /// How much free space grew while it ran, measured. Anything else writing to the disk at the same
    /// time counts too, and macOS can take a moment to release space.
    public var measuredReclaimedBytes: Int64?

    public init(id: String, confirmed: Bool, maintenance: CLIMaintenance, executable: String? = nil) {
        self.id = id
        self.confirmed = confirmed
        self.maintenance = maintenance
        self.executable = executable
    }

    /// Fills in what running it showed.
    public mutating func record(status: Int32, output: String, before: Int64, after: Int64) {
        exitStatus = status
        self.output = String(output.suffix(2_000))
        freeBytesBefore = before
        freeBytesAfter = after
        measuredReclaimedBytes = FreedSpace(estimate: nil, before: before, after: after).gained
    }
}

/// Which versions are talking and what they support, so a client can tell what's safe to call.
public struct CLICapabilities: Codable, Equatable, Sendable {
    public struct Operation: Codable, Equatable, Sendable {
        public var name: String
        public var usage: String
        /// Whether it can change files or start work. Every one that does previews without --yes.
        public var changesThings: Bool
        public var needsConfirmation: Bool

        public init(name: String, usage: String, changesThings: Bool = false, needsConfirmation: Bool = false) {
            self.name = name
            self.usage = usage
            self.changesThings = changesThings
            self.needsConfirmation = needsConfirmation
        }
    }

    public var appVersion: String?
    public var cliVersion: String?
    /// The protocol the running app speaks. Nil from apps older than this field.
    public var protocolVersion: Int?
    public var cliProtocolVersion: Int?
    /// What the running app supports. Empty when it's too old to say.
    public var operations: [Operation]
    /// Whether the command can delete from the Trash for good. True from apps that take
    /// `diskforecast purge <batch> --yes`, which deletes one named trash batch and nothing else.
    /// Emptying the whole Trash stays in the app, where the person does it.
    public var trashPurge: Bool
    /// Versions that don't match, said plainly. Empty when everything matches.
    public var mismatches: [String]

    public init(
        appVersion: String?, protocolVersion: Int?, operations: [Operation], trashPurge: Bool = false,
        mismatches: [String] = []
    ) {
        self.appVersion = appVersion
        self.protocolVersion = protocolVersion
        self.operations = operations
        self.trashPurge = trashPurge
        self.mismatches = mismatches
    }

    /// What this app supports.
    public static func app(version: String?) -> CLICapabilities {
        let operations = [
            Operation(name: "status", usage: "diskforecast status [--need <size>] [--json]"),
            Operation(name: "changes", usage: "diskforecast changes [--days 7] [--json]"),
            Operation(name: "cleanup", usage: "diskforecast cleanup [--summary] [--group <g>] [--id <id>] "
                + "[--path <dir>] [--min-size <size>] [--older-than <days>] [--eligible] [--limit <n>] [--cursor <c>] "
                + "[--candidate <id>] [--by-repository] "
                + "[--target <size> [--reserve <size>] [--include models,builds]] [--json]"),
            Operation(name: "capabilities", usage: "diskforecast capabilities [--json]"),
            Operation(name: "usage", usage: "diskforecast usage [--outside] [--json]"),
            Operation(name: "cloud-storage", usage: "diskforecast cloud-storage [--json]"),
            Operation(name: "scan", usage: "diskforecast scan [--wait] [--timeout <90s|5m>] [--job <id>] "
                + "[--jsonl] [--cancel] [<id or path>...] [--json]", changesThings: true),
            Operation(name: "trash", usage: "diskforecast trash <id or path>... [--yes] [--inactive-only] "
                + "[--estimate-recovery] [--json]",
                      changesThings: true, needsConfirmation: true),
            Operation(name: "undo", usage: "diskforecast undo [--json]", changesThings: true),
            Operation(name: "purge", usage: "diskforecast purge <batch> [--yes] [--target <size> [--reserve <size>]] "
                + "[--json]",
                      changesThings: true, needsConfirmation: true),
            Operation(name: "reclaim", usage: "diskforecast reclaim <id> [--yes] [--json]",
                      changesThings: true, needsConfirmation: true),
            Operation(name: "open", usage: "diskforecast open forecast|cleanup|system-data|settings")
        ]
        return CLICapabilities(
            appVersion: version, protocolVersion: CLIProtocol.version, operations: operations,
            trashPurge: true, mismatches: []
        )
    }

    /// Adds the command's side and says where the two differ.
    public mutating func compare(cliVersion: String?, cliProtocol: Int = CLIProtocol.version) {
        self.cliVersion = cliVersion
        cliProtocolVersion = cliProtocol
        mismatches = Self.mismatches(
            app: appVersion, appProtocol: protocolVersion, cli: cliVersion, cliProtocol: cliProtocol
        )
    }

    public static func mismatches(app: String?, appProtocol: Int?, cli: String?, cliProtocol: Int) -> [String] {
        var found: [String] = []
        if let note = protocolNote(appProtocol: appProtocol, cliProtocol: cliProtocol) { found.append(note) }
        if let app, let cli, app != cli {
            found.append("The running Disk Forecast is \(app) and this command is \(cli).")
        }
        return found
    }

    /// Says when the app and this command speak different protocol versions. Nil when they match.
    public static func protocolNote(appProtocol: Int?, cliProtocol: Int = CLIProtocol.version) -> String? {
        guard let appProtocol else {
            return "The running Disk Forecast is older than this command, so newer options and fields are "
                + "missing. Quit it from the menu bar and open it again, or update it."
        }
        if appProtocol > cliProtocol {
            return "The running Disk Forecast is newer than this command (protocol \(appProtocol), not "
                + "\(cliProtocol)), so fields this command doesn't know are left out. Use the diskforecast "
                + "command inside the app."
        }
        if appProtocol < cliProtocol {
            return "The running Disk Forecast is older than this command (protocol \(appProtocol), not "
                + "\(cliProtocol)), so newer options are refused. Quit it from the menu bar and open it again."
        }
        return nil
    }
}
