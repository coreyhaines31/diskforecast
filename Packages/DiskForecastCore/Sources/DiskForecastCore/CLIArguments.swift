import Foundation

/// What the `diskforecast` command was asked to do.
public enum CLICommand: Equatable, Sendable {
    /// `wait`: for scan, keep going until the scan finishes. `needBytes`: for status, check
    /// there's room for that much. `target`: for purge, say how far free space is from it after.
    case send(CLIRequest, json: Bool, wait: Bool = false, needBytes: Int64? = nil, target: CLIFreeSpaceTarget? = nil)
    /// `scan` with --timeout, --job, or --jsonl: start a scan, or follow `job` without starting one,
    /// and wait up to `timeout` seconds (nil for the usual half hour). `jsonl` prints a line per update.
    case watchScan(job: String?, timeout: TimeInterval?, json: Bool, jsonl: Bool)
    case help
    case version
}

public struct CLIUsageError: Error, Equatable, Sendable {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }
}

public enum CLIArguments {
    public static func parse(_ arguments: [String]) throws(CLIUsageError) -> CLICommand {
        guard let name = arguments.first else { return .help }
        var options = Options(command: name, arguments: Array(arguments.dropFirst()))
        switch name {
        case "help", "-h", "--help": return .help
        case "version", "-v", "--version": return .version
        case "status", "undo":
            try options.parse(allowing: name == "status" ? ["--need"] : [])
            try options.noPositionals()
            let request = CLIRequest(action: CLIRequest.Action(rawValue: name) ?? .status)
            return .send(request, json: options.json, needBytes: options.need)
        case "changes":
            try options.parse(allowing: ["--days"])
            try options.noPositionals()
            return .send(CLIRequest(action: .changes, days: options.days ?? 7), json: options.json)
        case "scan":
            try options.parse(allowing: ["--wait", "--timeout", "--job", "--jsonl", "--cancel"])
            return try scan(options)
        case "trash":
            try options.parse(allowing: ["--yes", "--inactive-only", "--estimate-recovery"])
            guard !options.positionals.isEmpty else {
                throw CLIUsageError("Name what to move, like: diskforecast trash xcode-derived-data")
            }
            var request = CLIRequest(
                action: .trash, targets: options.positionals, confirmed: options.yes, inactiveOnly: options.inactiveOnly
            )
            request.estimateRecovery = options.estimateRecovery
            return .send(request, json: options.json)
        case "open":
            try options.parse()
            return .send(CLIRequest(action: .open, window: try window(options.positionals)), json: options.json)
        default:
            return try parseMore(name, options: &options)
        }
    }

    /// Commands added after the first few, kept apart so `parse` stays short.
    private static func parseMore(_ name: String, options: inout Options) throws(CLIUsageError) -> CLICommand {
        switch name {
        case "cleanup":
            try options.parse(allowing: CLICleanupQuery.switches.union(CLICleanupQuery.valueOptions))
            try options.noPositionals()
            let query = try CLICleanupQuery(options: options.values)
            return .send(CLIRequest(action: .cleanup, cleanupQuery: query), json: options.json)
        case "purge":
            try options.parse(allowing: ["--yes", "--target", "--reserve"])
            guard options.positionals.count == 1, TrashBatch.isValidID(options.positionals[0]) else {
                throw CLIUsageError("Name one trash batch, like: diskforecast purge 20261207-143012-3fa9c1. "
                    + "diskforecast trash --yes prints the batch it made.")
            }
            let request = CLIRequest(action: .purge, confirmed: options.yes, batch: options.positionals[0])
            let target = try CLIFreeSpaceTarget(options: options.values, allowInclude: false)
            return .send(request, json: options.json, target: target)
        default:
            return try maintenance(name, options)
        }
    }

    /// `capabilities` and `reclaim`, or an unknown command.
    private static func maintenance(_ name: String, _ options: Options) throws(CLIUsageError) -> CLICommand {
        var options = options
        switch name {
        case "capabilities":
            try options.parse()
            try options.noPositionals()
            return .send(CLIRequest(action: .capabilities), json: options.json)
        case "reclaim":
            try options.parse(allowing: ["--yes"])
            guard options.positionals.count == 1 else {
                throw CLIUsageError("Name one cleanup item to reclaim, like: diskforecast reclaim pnpm-store")
            }
            return .send(CLIRequest(action: .reclaim, targets: options.positionals, confirmed: options.yes),
                         json: options.json)
        case "usage":
            try options.parse(allowing: ["--outside"])
            try options.noPositionals()
            return .send(CLIRequest(action: .usage, outside: options.outside ? true : nil), json: options.json)
        case "cloud-storage":
            try options.parse()
            try options.noPositionals()
            return .send(CLIRequest(action: .cloudStorage), json: options.json)
        default:
            throw CLIUsageError("Unknown command: \(name)")
        }
    }

    private static func scan(_ options: Options) throws(CLIUsageError) -> CLICommand {
        let watching = options.timeout != nil || options.job != nil || options.jsonl
        if options.cancel {
            guard !watching, !options.wait else { throw CLIUsageError("--cancel takes no other options.") }
            try options.noPositionals()
            return .send(CLIRequest(action: .cancelScan), json: options.json)
        }
        if !options.positionals.isEmpty {
            guard !watching, !options.wait else {
                throw CLIUsageError("Measuring items again finishes on its own, so it takes no --wait.")
            }
            return .send(CLIRequest(action: .refresh, targets: options.positionals), json: options.json)
        }
        guard watching else { return .send(CLIRequest(action: .scan), json: options.json, wait: options.wait) }
        // Following a job without --wait or --timeout just reports where it's got to.
        let timeout = options.timeout ?? (options.job != nil && !options.wait && !options.jsonl ? 0 : nil)
        return .watchScan(job: options.job, timeout: timeout, json: options.json, jsonl: options.jsonl)
    }

    private static func window(_ names: [String]) throws(CLIUsageError) -> CLIRequest.Window {
        guard names.count == 1, let window = CLIRequest.Window(rawValue: names[0]) else {
            let all = CLIRequest.Window.allCases.map(\.rawValue).joined(separator: ", ")
            throw CLIUsageError("Name a window to open: \(all).")
        }
        return window
    }

    private struct Options {
        let command: String
        var arguments: [String]
        var positionals: [String] = []
        var json = false
        var wait = false
        var yes = false
        /// Nil unless asked for, so requests stay as they were without it.
        var inactiveOnly: Bool?
        var estimateRecovery: Bool?
        var days: Int?
        var need: Int64?
        var timeout: TimeInterval?
        var job: String?
        var jsonl = false
        var cancel = false
        var outside = false
        /// Options added later, by name: what followed each, or "" for one that takes nothing.
        var values: [String: [String]] = [:]

        init(command: String, arguments: [String]) {
            self.command = command
            self.arguments = arguments
        }

        mutating func parse(allowing allowed: Set<String> = []) throws(CLIUsageError) {
            while !arguments.isEmpty {
                let argument = arguments.removeFirst()
                guard argument.hasPrefix("-") else {
                    positionals.append(argument)
                    continue
                }
                guard argument == "--json" || allowed.contains(argument) else {
                    throw CLIUsageError("Unknown option for \(command): \(argument)")
                }
                switch argument {
                case "--json", "--wait", "--yes", "--inactive-only", "--jsonl", "--cancel", "--outside",
                     "--estimate-recovery":
                    turnOn(argument)
                case "--days", "--need", "--timeout", "--job": try parseValue(of: argument)
                default: try collect(argument)
                }
            }
        }

        /// Sets an on/off option like --yes.
        private mutating func turnOn(_ option: String) {
            switch option {
            case "--json": json = true
            case "--wait": wait = true
            case "--yes": yes = true
            case "--inactive-only": inactiveOnly = true
            case "--jsonl": jsonl = true
            case "--outside": outside = true
            case "--estimate-recovery": estimateRecovery = true
            default: cancel = true
            }
        }

        /// Notes an option added later, with the value that follows it unless it's an on/off one.
        private mutating func collect(_ option: String) throws(CLIUsageError) {
            guard !CLICleanupQuery.switches.contains(option) else {
                values[option, default: []].append("")
                return
            }
            guard let value = arguments.first, !value.hasPrefix("-") else {
                throw CLIUsageError("\(option) needs a value.")
            }
            arguments.removeFirst()
            values[option, default: []].append(value)
        }

        /// Reads the value that follows an option like --days 30.
        private mutating func parseValue(of option: String) throws(CLIUsageError) {
            let value = arguments.first ?? ""
            if option == "--timeout" {
                guard let seconds = ScanWait.seconds(value) else {
                    throw CLIUsageError("--timeout needs a wait up to a day, like --timeout 90, 5m, or 1h.")
                }
                timeout = seconds
            } else if option == "--job" {
                guard !value.isEmpty, !value.hasPrefix("-") else {
                    throw CLIUsageError("--job needs the ID a scan reported, like --job 3f2a9c1e.")
                }
                job = value
            } else if option == "--days" {
                guard let number = Int(value), (1...120).contains(number) else {
                    throw CLIUsageError("--days needs a number of days from 1 to 120, like --days 30.")
                }
                days = number
            } else {
                guard let bytes = Bytes.parse(value) else {
                    throw CLIUsageError("--need needs a size, like --need 5GB or --need 500MB.")
                }
                need = bytes
            }
            arguments.removeFirst()
        }

        func noPositionals() throws(CLIUsageError) {
            if let extra = positionals.first {
                throw CLIUsageError("\(command) takes no \(extra).")
            }
        }
    }
}

/// Turns the names given to `diskforecast trash` into entries from the cleanup list. Only what's
/// on the list can be moved, so the command can't be used to throw away anything else.
public enum CLITrashTargets {
    public static func entries(
        for targets: [String], in items: [CleanupItem], home: String
    ) throws(CLIUsageError) -> [CleanupEntry] {
        var entries: [CleanupEntry] = []
        for target in targets {
            let path = target == "~" || target.hasPrefix("~/") ? home + target.dropFirst() : target
            let trimmed = path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
            let matched: [(CleanupItem, [CleanupEntry])]
            if let item = items.first(where: { $0.id == target }) {
                matched = [(item, item.entries)]
            } else {
                matched = items.compactMap { item in
                    // A candidate ID from diskforecast cleanup names one entry, like a path does.
                    let found = item.entries.filter {
                        $0.path == trimmed || CLICleanupReport.candidateID(item: item.id, path: $0.path) == target
                    }
                    return found.isEmpty ? nil : (item, found)
                }
            }
            guard !matched.isEmpty else {
                throw CLIUsageError(
                    "\(target) isn't on the cleanup list. Run diskforecast cleanup to see what can go."
                )
            }
            for (item, found) in matched {
                switch item.action {
                case .trash: break
                case .useTool(let tool):
                    throw CLIUsageError("\(item.title) is reclaimed with \(tool)'s own command, not the Trash. "
                        + "See it with: diskforecast reclaim \(item.id)")
                case .useApp(let app, _):
                    throw CLIUsageError("\(item.title) is reclaimed in \(app) itself, not the Trash.")
                }
                entries.append(contentsOf: found.filter { !entries.contains($0) })
            }
        }
        return entries
    }
}
