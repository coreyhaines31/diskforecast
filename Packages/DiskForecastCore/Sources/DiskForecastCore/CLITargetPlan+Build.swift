import Foundation

extension CLITargetPlan {
    /// At most this many exclusions are listed; `excludedOmitted` counts the rest.
    static let shownExclusions = 50

    /// Plans from `items` toward `query.target`: the candidates the query's other filters match, the
    /// cheapest to get back first, each checked for overlap and for a running program using it. Only
    /// regenerable output and dependencies are chosen, and models or recent build folders when
    /// `--include` says so. Tool-managed stores, app-native cleanup, and the user's own files never
    /// are: they're listed as decisions.
    public init(
        items: [CleanupItem], query: CLICleanupQuery, home: String, disk: (free: Int64, capacity: Int64),
        report: CLICleanupReport, trashBytes: Int64? = nil,
        inUse: (CleanupEntry) -> String? = { _ in nil },
        recovery: (CleanupEntry) -> CleanupRecovery? = { _ in nil }
    ) throws(CLIUsageError) {
        guard let target = query.target else { throw CLIUsageError("A plan needs a --target, like --target 100GB.") }
        if Headroom.assess(freeBytes: disk.free, capacityBytes: disk.capacity, targetBytes: target.neededFreeBytes,
                           outlook: .steady) == .unavailable {
            throw CLIUsageError("Choose a target, with its reserve, smaller than the disk "
                + "(\(Bytes.format(disk.capacity))).")
        }
        var scope = query
        scope.target = nil
        let matched = try CLICleanupReport.filter(
            items.flatMap { item in item.entries.map { (item, $0) } }, by: scope, home: home, inUse: inUse
        )
        let include = Set(target.include ?? [])
        let picks = matched.compactMap { Pick($0.0, $0.1, include: include, recovery: recovery) }
        let need = max(0, target.neededFreeBytes - disk.free)
        let selection = Selection.choose(from: picks, need: need, inUse: inUse)
        self.init(
            target: target, freeBytes: disk.free, shortfallBytes: need, snapshot: report.snapshot,
            scannedAt: report.scannedAt, stale: report.stale || report.scanning, reachable: false, confidence: "",
            selected: selection.chosen.map(\.candidate), selectedBytes: selection.chosen.reduce(0) { $0 + $1.bytes },
            expectedBytes: selection.expected, remainingShortfallBytes: max(0, need - selection.expected),
            excluded: Array(selection.excluded.prefix(Self.shownExclusions)),
            excludedOmitted: max(0, selection.excluded.count - Self.shownExclusions),
            blockedBytes: selection.blockedBytes,
            decisions: Self.decisions(matched, chosen: picks, include: include),
            trashBytes: trashBytes.map { max(0, $0) }, commands: [], notes: []
        )
        reachable = remainingShortfallBytes == 0
        confidence = stale || !reachable ? "low" : selection.chosen.allSatisfy { $0.basis == "measured" } ? "high"
            : "medium"
        commands = makeCommands()
        notes = makeNotes(sharedLeft: selection.sharedLeft, programs: selection.programs)
    }

    /// The rest of the matched list by item, largest first: what the plan won't choose and why.
    private static func decisions(
        _ matched: [(CleanupItem, CleanupEntry)], chosen picks: [Pick], include: Set<String>
    ) -> [CLIPlanOption] {
        let considered = Set(picks.map { "\($0.item.id)\t\($0.entry.path)" })
        var byItem: [String: (item: CleanupItem, entries: [CleanupEntry])] = [:]
        for (item, entry) in matched where !considered.contains("\(item.id)\t\(entry.path)") {
            byItem[item.id, default: (item, [])].entries.append(entry)
        }
        return byItem.values.map { item, entries in
            let decision = CleanupDecision.of(item, entries[0])
            return CLIPlanOption(
                item: item.id, title: item.title, kind: decision.rawValue, candidates: entries.count,
                bytes: entries.reduce(0) { $0 + $1.bytes }, cost: decision.cost(of: item, entries[0]),
                howTo: howTo(item, decision)
            )
        }
        .filter { $0.bytes > 0 }
        .sorted { $0.bytes != $1.bytes ? $0.bytes > $1.bytes : $0.item < $1.item }
    }

    private static func howTo(_ item: CleanupItem, _ decision: CleanupDecision) -> String {
        if CleanupDecision.optInBuildItems.contains(item.id) {
            return "Add --include builds to let the plan choose build folders in recent projects."
        }
        return switch decision {
        case .model: "Add --include models to let the plan choose them."
        case .toolManaged: "Run diskforecast reclaim \(item.id) to see what its tool would free, then decide."
        case .appNative: "Open the app and remove what you don't need there."
        default: "Review it yourself; a plan never chooses your files to reach a target."
        }
    }

    private func makeCommands() -> [String] {
        guard shortfallBytes > 0 else { return [] }
        var commands = stale ? ["diskforecast scan --wait"] : []
        guard !selected.isEmpty else { return commands }
        commands.append("diskforecast trash " + selected.map(\.id).joined(separator: " ") + " --inactive-only --yes")
        commands.append("diskforecast purge <batch> --yes \(target.arguments)")
        return commands
    }

    private func makeNotes(sharedLeft: Int, programs: [String]) -> [String] {
        let wanted = Bytes.format(target.targetFreeBytes)
            + (target.reserveBytes.map { " plus a \(Bytes.format($0)) reserve" } ?? "")
        guard shortfallBytes > 0 else {
            return ["\(Bytes.format(freeBytes)) is free, which already meets \(wanted). Nothing needs to go."]
        }
        var notes = ["\(Bytes.format(freeBytes)) is free: \(Bytes.format(shortfallBytes)) short of \(wanted)."]
        if stale {
            notes.append("The cleanup list is out of date or being measured again. Measure first, then plan again; "
                + "the sizes below may have changed.")
        }
        if reachable {
            notes.append("These \(selected.count) are expected to give back about \(Bytes.format(expectedBytes)) "
                + "(\(Bytes.format(selectedBytes)) on the list).")
        } else {
            notes.append("What the plan may choose gives back about \(Bytes.format(expectedBytes)), "
                + "\(Bytes.format(remainingShortfallBytes)) short. The rest needs your decisions, listed below.")
        }
        if blockedBytes > 0 {
            notes.append("\(Bytes.format(blockedBytes)) more is in use by \(programs.joined(separator: ", ")) "
                + "and was left. Quit what you can, then plan again.")
        }
        if sharedLeft > 0 {
            notes.append("\(sharedLeft) shares files with ones that stay, so removing it frees little; not counted.")
        }
        if !selected.isEmpty {
            notes.append("Nothing runs until you run the commands. trash moves the selection to the Trash as one "
                + "batch, which frees nothing yet and can be undone; purge deletes only that batch for good and "
                + "measures what came back.")
        }
        if let trashBytes, trashBytes >= 1_000_000_000 {
            notes.append("The Trash already holds \(Bytes.format(trashBytes)). Emptying it deletes everything in "
                + "it, not just this plan, so it's your decision and isn't counted here.")
        }
        return notes
    }
}

/// One candidate the plan may choose, with what it's expected to give back.
struct Pick {
    let item: CleanupItem
    let entry: CleanupEntry
    let decision: CleanupDecision
    let recovery: CleanupRecovery?
    /// Cheapest to get back first: what comes back on its own, then a rebuild, a reinstall, a download.
    let rank: Int

    init?(
        _ item: CleanupItem, _ entry: CleanupEntry, include: Set<String>,
        recovery: (CleanupEntry) -> CleanupRecovery?
    ) {
        let decision = CleanupDecision.of(item, entry)
        switch decision {
        case .regenerable, .dependency:
            let optIn = CleanupDecision.optInBuildItems.contains(item.id)
            guard !optIn || include.contains("builds") else { return nil }
            let restore = entry.rebuildable?.restoreCost ?? .regenerates
            let regenerates = decision == .regenerable && restore == .regenerates
            rank = (decision == .dependency ? 2 : regenerates ? 0 : 1) + (optIn ? 3 : 0)
        case .model:
            guard include.contains("models") else { return nil }
            rank = 6
        default:
            return nil
        }
        self.item = item
        self.entry = entry
        self.decision = decision
        self.recovery = recovery(entry)
    }

    var id: String { CLICleanupReport.candidateID(item: item.id, path: entry.path) }
    var bytes: Int64 { entry.bytes }
    var expected: Int64 { recovery?.expectedBytes ?? entry.bytes }
    var basis: String { recovery?.basis.rawValue ?? "estimate" }
    var paths: [String] { [entry.path] + entry.companions }

    var candidate: CLIPlanCandidate {
        CLIPlanCandidate(
            id: id, item: item.id, kind: decision.rawValue, path: entry.path, bytes: bytes, expectedBytes: expected,
            recovery: basis, cost: decision.cost(of: item, entry)
        )
    }

    func overlaps(_ other: Pick) -> String? {
        for mine in paths {
            for theirs in other.paths where mine == theirs || mine.hasPrefix(theirs + "/")
                || theirs.hasPrefix(mine + "/") {
                return theirs
            }
        }
        return nil
    }
}

/// Choosing picks until what they're expected to give back covers the need.
struct Selection {
    var chosen: [Pick] = []
    var excluded: [CLIPlanExclusion] = []
    var blockedBytes: Int64 = 0
    var programs: [String] = []
    var sharedLeft = 0

    var expected: Int64 { chosen.reduce(0) { $0 + $1.expected } }

    /// Rank by rank, the smallest pick that covers what's still needed, or else the largest, so a few
    /// gigabytes short doesn't take a 50 GB folder when a 3 GB one does.
    static func choose(from picks: [Pick], need: Int64, inUse: (CleanupEntry) -> String?) -> Selection {
        var selection = Selection()
        var remaining = need
        for rank in Set(picks.map(\.rank)).sorted() where remaining > 0 {
            var pool = picks.filter { $0.rank == rank }.sorted(by: order)
            while remaining > 0, !pool.isEmpty {
                let index = pool.lastIndex { $0.expected >= remaining } ?? 0
                let next = pool.remove(at: index)
                guard selection.accepts(next, inUse: inUse) else { continue }
                selection.chosen.append(next)
                remaining -= next.expected
            }
        }
        return selection
    }

    /// Largest expected first, then by path and item, so a snapshot always plans the same way.
    private static func order(_ one: Pick, _ other: Pick) -> Bool {
        if one.expected != other.expected { return one.expected > other.expected }
        return one.entry.path != other.entry.path ? one.entry.path < other.entry.path : one.item.id < other.item.id
    }

    /// Whether `pick` can join, noting why when it can't.
    private mutating func accepts(_ pick: Pick, inUse: (CleanupEntry) -> String?) -> Bool {
        if pick.expected <= 0 {
            sharedLeft += 1
            exclude(pick, "It shares its files with ones that stay, so removing it frees little.")
            return false
        }
        if let covered = chosen.lazy.compactMap({ pick.overlaps($0) }).first {
            exclude(pick, "Overlaps \(covered), already in the plan, so it isn't counted twice.")
            return false
        }
        if let program = inUse(pick.entry) {
            blockedBytes += pick.expected
            if !programs.contains(program) { programs.append(program) }
            exclude(pick, "\(program) is using it.", program: program)
            return false
        }
        return true
    }

    private mutating func exclude(_ pick: Pick, _ reason: String, program: String? = nil) {
        excluded.append(CLIPlanExclusion(
            id: pick.id, path: pick.entry.path, bytes: pick.bytes, reason: reason, program: program
        ))
    }
}
