import Foundation

/// `cleanup --by-repository`: build and dependency folders grouped by repository, checkout, and the
/// folder each checkout sits in, one page of repositories at a time.
public struct CLIRepositoryReport: Codable, Equatable, Sendable {
    public static let accounting = "Sizes are what the cleanup list attributes: storage shared by hard links or "
        + "clones counts once, at the first place the scan met it, and a checkout's own size isn't added on top of "
        + "its dependency folders. Selecting a folder selects only that folder, never its checkout or workspace."

    public var accounting: String
    /// Every matched repository, whatever the page.
    public var repositories: Int
    public var checkouts: Int
    public var bytes: Int64
    /// What extra worktrees and copies add beyond each repository's biggest checkout.
    public var repeatedBytes: Int64
    /// What a reinstall or rebuild brings back: folders with nothing held in them.
    public var reinstallableBytes: Int64
    /// The folders checkouts sit in, largest first, up to the page size.
    public var workspaces: [CLIWorkspaceTotals]
    /// This page of repositories, largest first.
    public var groups: [CLIRepositoryGroup]
    public var omitted: Int
    public var nextCursor: String?
}

public struct CLIWorkspaceTotals: Codable, Equatable, Sendable {
    public var path: String
    public var checkouts: Int
    public var repositories: Int
    public var bytes: Int64
}

public struct CLIRepositoryGroup: Codable, Equatable, Sendable {
    public var key: String
    public var name: String
    public var bytes: Int64
    public var repeatedBytes: Int64
    public var reinstallableBytes: Int64
    /// Nil for a summary.
    public var checkouts: [CLIRepositoryCheckout]?
    public var checkoutCount: Int
}

public struct CLIRepositoryCheckout: Codable, Equatable, Sendable {
    public var path: String
    /// primary, worktree, copy, or unversioned.
    public var kind: String
    public var workspace: String
    public var bytes: Int64
    /// By what bringing it back takes: install, rebuild, regenerates; and held, which a rebuild wouldn't.
    public var installBytes: Int64
    public var rebuildBytes: Int64
    public var regeneratesBytes: Int64
    public var heldBytes: Int64
    /// inUse, active (worked in this week), recentButUnused (changed this month, not worked in), or idle.
    public var activity: String
    /// high when git or an agent conversation dates the last work; low when only file dates do.
    public var activityConfidence: String
    public var lastWorkedIn: Date?
    public var lastChanged: Date
    /// Changed files or unpushed commits only here. Its dependency folders can go; the checkout stays.
    public var localWork: String?
    public var activeTools: [String]?
    public var folders: [CLIDependencyFolder]
}

public struct CLIDependencyFolder: Codable, Equatable, Sendable {
    public var path: String
    public var kind: String
    public var restore: String
    public var bytes: Int64
    public var held: String?
    public var usedBy: [String]?
    /// Its ID on the cleanup list, for trash or --candidate. Nil when it isn't listed.
    public var candidate: String?
    /// Whether trash could take it now: listed, nothing held in it, and nothing using it.
    public var selectable: Bool
}

extension CLIRepositoryReport {
    /// Answers `query` from `groups`: --path keeps checkouts under a folder, --min-size keeps
    /// repositories that big, --limit and --cursor page through them, --summary leaves out checkouts.
    /// `listed` gives each folder's candidate ID on the cleanup list.
    public init(
        _ grouped: DependencyGroups, query: CLICleanupQuery, home: String, snapshot: String,
        listed: [String: String], now: Date = Date()
    ) throws(CLIUsageError) {
        let prefix = query.pathPrefix.map { Self.expand($0, home: home) }
        let matched = grouped.repositories.compactMap { repository -> DependencyGroups.Repository? in
            var repository = repository
            if let prefix {
                repository.checkouts = repository.checkouts.filter {
                    $0.path == prefix || $0.path.hasPrefix(prefix + "/")
                }
            }
            guard !repository.checkouts.isEmpty, repository.bytes >= (query.minBytes ?? 0) else { return nil }
            return repository
        }
        let limit = min(max(query.limit ?? CLICleanupReport.defaultLimit, 1), CLICleanupReport.maxLimit)
        let offset = try Self.offset(of: query.cursor, snapshot: snapshot)
        let page = matched.dropFirst(offset).prefix(limit)
        let checkouts = matched.flatMap(\.checkouts)
        accounting = Self.accounting
        repositories = matched.count
        self.checkouts = checkouts.count
        bytes = matched.reduce(0) { $0 + $1.bytes }
        repeatedBytes = matched.reduce(0) { $0 + $1.repeatedBytes }
        reinstallableBytes = checkouts.flatMap(\.folders).filter { $0.held == nil }.reduce(0) { $0 + $1.bytes }
        workspaces = Self.workspaces(matched, limit: limit)
        groups = page.map { Self.group($0, summary: query.summaryOnly == true, listed: listed, now: now) }
        omitted = matched.count - page.count
        let end = offset + page.count
        nextCursor = end < matched.count ? "\(snapshot):\(end)" : nil
    }

    private static func workspaces(_ repositories: [DependencyGroups.Repository], limit: Int) -> [CLIWorkspaceTotals] {
        struct Found {
            var checkouts = 0
            var repositories: Set<String> = []
            var bytes: Int64 = 0
        }
        var byWorkspace: [String: Found] = [:]
        for repository in repositories {
            for checkout in repository.checkouts {
                var totals = byWorkspace[checkout.workspace] ?? Found()
                totals.checkouts += 1
                totals.repositories.insert(repository.key)
                totals.bytes += checkout.bytes
                byWorkspace[checkout.workspace] = totals
            }
        }
        let totals: [CLIWorkspaceTotals] = byWorkspace.map { path, found in
            CLIWorkspaceTotals(
                path: path, checkouts: found.checkouts, repositories: found.repositories.count, bytes: found.bytes
            )
        }
        let sorted = totals.sorted { one, other in
            one.bytes != other.bytes ? one.bytes > other.bytes : one.path < other.path
        }
        return Array(sorted.prefix(limit))
    }

    private static func group(
        _ repository: DependencyGroups.Repository, summary: Bool, listed: [String: String], now: Date
    ) -> CLIRepositoryGroup {
        CLIRepositoryGroup(
            key: repository.key, name: repository.name, bytes: repository.bytes,
            repeatedBytes: repository.repeatedBytes,
            reinstallableBytes: repository.checkouts.flatMap(\.folders).filter { $0.held == nil }
                .reduce(0) { $0 + $1.bytes },
            checkouts: summary ? nil : repository.checkouts.map { CLIRepositoryCheckout($0, listed: listed, now: now) },
            checkoutCount: repository.checkouts.count
        )
    }

    private static func expand(_ path: String, home: String) -> String {
        let full = path == "~" || path.hasPrefix("~/") ? home + path.dropFirst() : path
        return full.count > 1 && full.hasSuffix("/") ? String(full.dropLast()) : full
    }

    private static func offset(of cursor: String?, snapshot: String) throws(CLIUsageError) -> Int {
        guard let cursor else { return 0 }
        let parts = cursor.split(separator: ":")
        guard parts.count == 2, parts[0] == snapshot, let offset = Int(parts[1]), offset >= 0 else {
            throw CLIUsageError("That cursor isn't from this cleanup list; it may have changed since. "
                + "Ask again without --cursor.")
        }
        return offset
    }
}

extension CLIRepositoryCheckout {
    init(_ checkout: DependencyGroups.Checkout, listed: [String: String], now: Date) {
        func sum(_ include: (DependencyGroups.Folder) -> Bool) -> Int64 {
            checkout.folders.filter(include).reduce(0) { $0 + $1.bytes }
        }
        path = checkout.path
        kind = checkout.kind.rawValue
        workspace = checkout.workspace
        bytes = checkout.bytes
        installBytes = sum { $0.held == nil && $0.kind.restoreCost == .install }
        rebuildBytes = sum { $0.held == nil && $0.kind.restoreCost == .rebuild }
        regeneratesBytes = sum { $0.held == nil && $0.kind.restoreCost == .regenerates }
        heldBytes = sum { $0.held != nil }
        let tools = checkout.folders.flatMap(\.usedBy).reduce(into: [String]()) { found, name in
            if !found.contains(name) { found.append(name) }
        }
        activeTools = tools.isEmpty ? nil : tools
        activity = Self.activity(checkout, inUse: !tools.isEmpty, now: now)
        activityConfidence = checkout.lastWorkedIn == nil ? "low" : "high"
        lastWorkedIn = checkout.lastWorkedIn
        lastChanged = checkout.lastChanged
        localWork = checkout.localWork
        folders = checkout.folders.map { folder in
            let candidate = listed[folder.path]
            return CLIDependencyFolder(
                path: folder.path, kind: folder.kind.rawValue, restore: folder.kind.restoreCost.rawValue,
                bytes: folder.bytes, held: folder.held, usedBy: folder.usedBy.isEmpty ? nil : folder.usedBy,
                candidate: candidate, selectable: candidate != nil && folder.held == nil && folder.usedBy.isEmpty
            )
        }
    }

    static func activity(_ checkout: DependencyGroups.Checkout, inUse: Bool, now: Date) -> String {
        if inUse { return "inUse" }
        if let worked = checkout.lastWorkedIn, now.timeIntervalSince(worked) < CleanupCatalog.quietAfter {
            return "active"
        }
        return now.timeIntervalSince(checkout.lastChanged) < 30 * 86_400 ? "recentButUnused" : "idle"
    }
}
