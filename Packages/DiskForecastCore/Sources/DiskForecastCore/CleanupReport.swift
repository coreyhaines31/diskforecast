import Foundation

/// Which part of the cleanup list to send, so an agent working on one project or one shortfall
/// doesn't have to read, or be shown, the whole inventory. Every field is optional; a request
/// without a query gets the full list as before.
public struct CLICleanupQuery: Codable, Equatable, Sendable {
    /// Only the totals per group and item, with no paths.
    public var summaryOnly: Bool?
    /// safeToClear and/or worthALook.
    public var groups: [String]?
    /// Item (rule) IDs, like stale-builds.
    public var items: [String]?
    /// Only entries at or under this path. `~` is the home folder.
    public var pathPrefix: String?
    public var minBytes: Int64?
    /// Only what `diskforecast trash` could move now: not reclaimed with a tool, and not open in a
    /// running program.
    public var eligibleOnly: Bool?
    /// Candidates per page. Default 50.
    public var limit: Int?
    /// `nextCursor` from the page before.
    public var cursor: String?
    /// Candidate IDs to fetch, whatever the other filters say.
    public var candidates: [String]?
    /// Only entries known to be at least this many days old, like old screenshots. Entries whose
    /// age isn't recorded are left out.
    public var olderThanDays: Int?
    /// Group build and dependency folders by repository, checkout, and workspace instead, paged by
    /// repository. Nil from commands older than this field.
    public var byRepository: Bool?
    /// Plan a selection that reaches this free space, from what the other filters match. The answer
    /// is a summary with a `plan`. Nil from commands older than this field.
    public var target: CLIFreeSpaceTarget?

    public init(
        summaryOnly: Bool? = nil, groups: [String]? = nil, items: [String]? = nil, pathPrefix: String? = nil,
        minBytes: Int64? = nil, eligibleOnly: Bool? = nil, limit: Int? = nil, cursor: String? = nil,
        candidates: [String]? = nil, olderThanDays: Int? = nil, byRepository: Bool? = nil,
        target: CLIFreeSpaceTarget? = nil
    ) {
        self.summaryOnly = summaryOnly
        self.groups = groups
        self.items = items
        self.pathPrefix = pathPrefix
        self.minBytes = minBytes
        self.eligibleOnly = eligibleOnly
        self.limit = limit
        self.cursor = cursor
        self.candidates = candidates
        self.olderThanDays = olderThanDays
        self.byRepository = byRepository
        self.target = target
    }
}

extension CLICleanupQuery {
    /// `diskforecast cleanup` options that take nothing.
    public static let switches: Set<String> = ["--summary", "--eligible", "--by-repository"]
    /// `diskforecast cleanup` options that take a value. All but --path, --min-size, --limit, and
    /// --cursor can be given more than once, or take a comma-separated list.
    public static let valueOptions = Set([
        "--group", "--id", "--path", "--min-size", "--limit", "--cursor", "--candidate", "--older-than"
    ]).union(CLIFreeSpaceTarget.options)

    /// The query the options ask for, or nil when none was given, for the full list as before.
    public init?(options: [String: [String]]) throws(CLIUsageError) {
        guard !options.isEmpty else { return nil }
        func list(_ option: String) -> [String]? {
            options[option].map { $0.flatMap { $0.split(separator: ",").map(String.init) } }
        }
        self.init(
            summaryOnly: options["--summary"] != nil ? true : nil, groups: list("--group"), items: list("--id"),
            pathPrefix: options["--path"]?.last, eligibleOnly: options["--eligible"] != nil ? true : nil,
            cursor: options["--cursor"]?.last, candidates: list("--candidate")
        )
        byRepository = options["--by-repository"] != nil ? true : nil
        for name in groups ?? [] { _ = try CLICleanupReport.group(named: name) }
        target = try CLIFreeSpaceTarget(options: options)
        if let size = options["--min-size"]?.last {
            guard let bytes = Bytes.parse(size) else {
                throw CLIUsageError("--min-size needs a size, like --min-size 1GB or --min-size 500MB.")
            }
            minBytes = bytes
        }
        if let limit = options["--limit"]?.last {
            guard let number = Int(limit), (1...CLICleanupReport.maxLimit).contains(number) else {
                throw CLIUsageError("--limit needs a number from 1 to \(CLICleanupReport.maxLimit), like --limit 20.")
            }
            self.limit = number
        }
        if let age = options["--older-than"]?.last {
            let digits = age.hasSuffix("d") ? String(age.dropLast()) : age
            guard let days = Int(digits), days >= 1 else {
                throw CLIUsageError("--older-than needs a number of days, like --older-than 30d.")
            }
            olderThanDays = days
        }
    }
}

/// A bounded view of the cleanup list: totals that always cover everything, the part that
/// matched, and one page of it, saying exactly what was left out.
public struct CLICleanupReport: Codable, Equatable, Sendable {
    public static let defaultLimit = 50
    public static let maxLimit = 1_000
    /// Disk Forecast rescans on its own after 12 hours; a list older than that is stale.
    public static let staleAfter: TimeInterval = 12 * 3_600

    /// Changes whenever the list does, after a scan or a trash run. A cursor only works on the
    /// snapshot it came from.
    public var snapshot: String
    public var scannedAt: Date?
    public var ageSeconds: Int?
    public var scanning: Bool
    public var stale: Bool
    /// What to run first when the list is stale or a scan is running. Nil when it's fresh.
    public var nextAction: CLINextAction?
    /// The whole list, whatever was asked.
    public var total: CLICleanupTotals
    /// What the filters matched.
    public var matched: CLICleanupTotals
    public var groups: [CLICleanupGroupTotals]
    /// Each matched item, without its entries.
    public var items: [CLICleanupItemTotals]
    /// This page of matched candidates, largest first. Nil for a summary.
    public var candidates: [CLICleanupCandidate]?
    /// Matched candidates not in this page. Zero means nothing was left out.
    public var omitted: Int
    /// Pass as --cursor for the next page. Nil on the last page.
    public var nextCursor: String?
    /// Candidate IDs asked for that aren't on the list now.
    public var missing: [String]?
    /// `--by-repository`: build and dependency folders by repository, paged by repository instead
    /// of candidates. Nil otherwise, and from apps older than this field.
    public var repositories: CLIRepositoryReport?
    /// `--target`: the selection that reaches it. Nil without a target, and from older apps.
    public var plan: CLITargetPlan?
}

public struct CLINextAction: Codable, Equatable, Sendable {
    public var command: String
    public var reason: String
}

public struct CLICleanupTotals: Codable, Equatable, Sendable {
    public var items: Int
    public var candidates: Int
    public var bytes: Int64
}

public struct CLICleanupGroupTotals: Codable, Equatable, Sendable {
    public var group: String
    public var items: Int
    public var candidates: Int
    public var bytes: Int64
}

public struct CLICleanupItemTotals: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var explanation: String
    public var group: String
    /// Nil when `diskforecast trash` can move it; otherwise the tool that reclaims it.
    public var tool: String?
    /// Matched candidates and their bytes, not the item's whole size.
    public var candidates: Int
    public var bytes: Int64
}

/// One entry on the cleanup list, with an ID that stays the same from scan to scan.
public struct CLICleanupCandidate: Codable, Equatable, Sendable {
    public var id: String
    public var item: String
    public var group: String
    public var path: String
    public var bytes: Int64
    public var detail: String?
    public var pullRequest: String?
    /// When it was made or last changed, for entries whose age is part of why they're listed.
    public var date: Date?
    /// Whether `diskforecast trash` could move it now.
    public var eligible: Bool
    /// Why not, when it isn't.
    public var reason: String?
}

extension CLICleanupReport {
    /// "stale-builds:3f9a0c1d2e4b": the item and a hash of the path, so it's the same in every scan
    /// that lists that path under that item.
    public static func candidateID(item: String, path: String) -> String {
        item + ":" + String(hash([path]), radix: 16).leftPadded(16).suffix(12)
    }

    /// A hash of the scan time and every entry, so any change to the list changes it.
    public static func snapshotID(of items: [CleanupItem], scannedAt: Date?) -> String {
        var parts = [String(Int(scannedAt?.timeIntervalSince1970 ?? 0))]
        for item in items {
            parts.append(item.id)
            parts += item.entries.map { "\($0.path)\t\($0.bytes)" }
        }
        return String(hash(parts), radix: 16).leftPadded(16)
    }

    /// FNV-1a, which is the same in every process, unlike Swift's `hashValue`.
    private static func hash(_ parts: [String]) -> UInt64 {
        var value: UInt64 = 0xcbf2_9ce4_8422_2325
        for part in parts {
            for byte in part.utf8 + [0] {
                value = (value ^ UInt64(byte)) &* 0x100_0000_01b3
            }
        }
        return value
    }

    /// Answers `query` from the cleanup list. `inUse` names a program using an entry, or any of its
    /// companions or parts, if one is.
    public init(
        items: [CleanupItem], query: CLICleanupQuery, home: String, scannedAt: Date?, scanning: Bool,
        now: Date = Date(), inUse: (CleanupEntry) -> String? = { _ in nil }
    ) throws(CLIUsageError) {
        snapshot = Self.snapshotID(of: items, scannedAt: scannedAt)
        self.scannedAt = scannedAt
        ageSeconds = scannedAt.map { max(0, Int(now.timeIntervalSince($0))) }
        self.scanning = scanning
        stale = scannedAt.map { now.timeIntervalSince($0) > Self.staleAfter } ?? true
        nextAction = Self.nextAction(stale: stale, scanning: scanning)
        let all = items.flatMap { item in item.entries.map { (item, $0) } }
        total = Self.totals(all)
        let matches: [(CleanupItem, CleanupEntry)]
        omitted = 0
        if let wanted = query.candidates, !wanted.isEmpty {
            let byID = Dictionary(all.map { (Self.candidateID(item: $0.0.id, path: $0.1.path), $0) }) { old, _ in old }
            matches = wanted.compactMap { byID[$0] }
            let missing = wanted.filter { byID[$0] == nil }
            self.missing = missing.isEmpty ? nil : missing
            candidates = matches.map { Self.candidate($0.0, $0.1, inUse: inUse) }
        } else {
            matches = try Self.filter(all, by: query, home: home, now: now, inUse: inUse)
            if query.summaryOnly == true || query.target != nil {
                omitted = matches.count
            } else {
                let page = try Self.page(matches, query: query, snapshot: snapshot, inUse: inUse)
                (candidates, omitted, nextCursor) = (page.candidates, page.omitted, page.nextCursor)
            }
        }
        matched = Self.totals(matches)
        groups = CleanupGroup.allCases.compactMap { group in
            let members = matches.filter { $0.0.group == group }
            guard !members.isEmpty else { return nil }
            let totals = Self.totals(members)
            return CLICleanupGroupTotals(
                group: group.rawValue, items: totals.items, candidates: totals.candidates, bytes: totals.bytes
            )
        }
        self.items = items.compactMap { item in
            let members = matches.filter { $0.0.id == item.id }
            guard !members.isEmpty else { return nil }
            return CLICleanupItemTotals(
                id: item.id, title: item.title, explanation: item.explanation, group: item.group.rawValue,
                tool: CLICleanupItem(item).tool, candidates: members.count,
                bytes: members.reduce(0) { $0 + $1.1.bytes }
            )
        }
    }

    /// One page of `matches`, from the cursor on, and what it left out.
    private static func page(
        _ matches: [(CleanupItem, CleanupEntry)], query: CLICleanupQuery, snapshot: String,
        inUse: (CleanupEntry) -> String?
    ) throws(CLIUsageError) -> Page {
        let offset = try offset(of: query.cursor, snapshot: snapshot)
        let slice = matches.dropFirst(offset).prefix(min(max(query.limit ?? defaultLimit, 1), maxLimit))
        let end = offset + slice.count
        return Page(
            candidates: slice.map { candidate($0.0, $0.1, inUse: inUse) }, omitted: matches.count - slice.count,
            nextCursor: end < matches.count ? "\(snapshot):\(end)" : nil
        )
    }

    private struct Page {
        let candidates: [CLICleanupCandidate]
        let omitted: Int
        let nextCursor: String?
    }

    private static func nextAction(stale: Bool, scanning: Bool) -> CLINextAction? {
        if scanning {
            return CLINextAction(
                command: "diskforecast scan --wait",
                reason: "A scan is running. This list is from the last one; wait for the new one, then ask again."
            )
        }
        guard stale else { return nil }
        return CLINextAction(
            command: "diskforecast scan --wait",
            reason: "This list is more than 12 hours old, or there's no scan yet. Measure again before acting on it."
        )
    }

    /// Largest first, then by path and item, so pages are the same every time for one snapshot.
    static func filter(
        _ all: [(CleanupItem, CleanupEntry)], by query: CLICleanupQuery, home: String, now: Date = Date(),
        inUse: (CleanupEntry) -> String?
    ) throws(CLIUsageError) -> [(CleanupItem, CleanupEntry)] {
        var groups: Set<CleanupGroup>?
        for name in query.groups ?? [] {
            groups = (groups ?? []).union([try group(named: name)])
        }
        let prefix = query.pathPrefix.map { expand($0, home: home) }
        return all.filter { item, entry in
            if let groups, !groups.contains(item.group) { return false }
            if let ids = query.items, !ids.contains(item.id) { return false }
            if let prefix, entry.path != prefix, !entry.path.hasPrefix(prefix == "/" ? "/" : prefix + "/") {
                return false
            }
            if let minBytes = query.minBytes, entry.bytes < minBytes { return false }
            if let days = query.olderThanDays {
                let cutoff = now.addingTimeInterval(-Double(days) * 86_400)
                guard let date = entry.date, date <= cutoff else { return false }
            }
            if query.eligibleOnly == true, ineligibility(item, entry, inUse: inUse) != nil { return false }
            return true
        }
        .sorted { first, second in
            if first.1.bytes != second.1.bytes { return first.1.bytes > second.1.bytes }
            if first.1.path != second.1.path { return first.1.path < second.1.path }
            return first.0.id < second.0.id
        }
    }

    /// Accepts safeToClear or safe-to-clear, and the same for worthALook.
    public static func group(named name: String) throws(CLIUsageError) -> CleanupGroup {
        let plain = name.replacingOccurrences(of: "-", with: "").lowercased()
        guard let group = CleanupGroup.allCases.first(where: { $0.rawValue.lowercased() == plain }) else {
            throw CLIUsageError("Groups are safeToClear and worthALook, not \(name).")
        }
        return group
    }

    private static func expand(_ path: String, home: String) -> String {
        let full = path == "~" || path.hasPrefix("~/") ? home + path.dropFirst() : path
        return full.count > 1 && full.hasSuffix("/") ? String(full.dropLast()) : full
    }

    private static func offset(of cursor: String?, snapshot: String) throws(CLIUsageError) -> Int {
        guard let cursor else { return 0 }
        let parts = cursor.split(separator: ":")
        guard parts.count == 2, let offset = Int(parts[1]), offset >= 0 else {
            throw CLIUsageError("That isn't a cursor from diskforecast cleanup: \(cursor).")
        }
        guard parts[0] == snapshot else {
            throw CLIUsageError("The cleanup list changed since that page was made (a scan or a trash run), "
                + "so its cursor no longer lines up. Ask again without --cursor.")
        }
        return offset
    }

    private static func ineligibility(
        _ item: CleanupItem, _ entry: CleanupEntry, inUse: (CleanupEntry) -> String?
    ) -> String? {
        if let tool = CLICleanupItem(item).tool { return "Reclaimed with \(tool)'s own command, not the Trash." }
        if let user = inUse(entry) { return "\(user) is using it. Quit \(user) first." }
        return nil
    }

    private static func candidate(
        _ item: CleanupItem, _ entry: CleanupEntry, inUse: (CleanupEntry) -> String?
    ) -> CLICleanupCandidate {
        let reason = ineligibility(item, entry, inUse: inUse)
        return CLICleanupCandidate(
            id: candidateID(item: item.id, path: entry.path), item: item.id, group: item.group.rawValue,
            path: entry.path, bytes: entry.bytes, detail: entry.detail, pullRequest: entry.pullRequest?.rawValue,
            date: entry.date, eligible: reason == nil, reason: reason
        )
    }

    private static func totals(_ entries: [(CleanupItem, CleanupEntry)]) -> CLICleanupTotals {
        CLICleanupTotals(
            items: Set(entries.map(\.0.id)).count, candidates: entries.count,
            bytes: entries.reduce(0) { $0 + $1.1.bytes }
        )
    }
}

private extension String {
    func leftPadded(_ width: Int) -> String {
        count >= width ? self : String(repeating: "0", count: width - count) + self
    }
}
