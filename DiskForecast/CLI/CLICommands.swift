import DiskForecastCore
import Foundation

/// Carries out what the `diskforecast` command asks for, from the same data the menu shows.
@MainActor
final class CLICommands {
    private let disk: DiskStatus
    private let scan: ScanModel
    private let snapshots: FolderSnapshotStore
    private let open: (CLIRequest.Window) -> Void

    init(
        disk: DiskStatus, scan: ScanModel, snapshots: FolderSnapshotStore,
        open: @escaping (CLIRequest.Window) -> Void
    ) {
        self.disk = disk
        self.scan = scan
        self.snapshots = snapshots
        self.open = open
    }

    func handle(_ request: CLIRequest) async -> CLIResponse {
        switch request.action {
        case .status:
            return statusResponse()
        case .changes:
            return changes(days: request.days ?? 7)
        case .cleanup:
            guard scan.result != nil else { return notScannedYet() }
            var notes: [String] = []
            if scan.isScanning { notes.append("A new scan is running. This list is from the last one.") }
            return CLIResponse(notes: notes, cleanup: cleanupItems())
        case .scan:
            return startScan()
        case .trash:
            return await trash(
                request.targets ?? [], confirmed: request.confirmed ?? false,
                inactiveOnly: request.inactiveOnly ?? false
            )
        case .undo:
            return undo()
        case .open:
            if let window = request.window { open(window) }
            return CLIResponse()
        }
    }

    private func startScan() -> CLIResponse {
        guard scan.activity == nil else {
            return CLIResponse(error: "A cleanup is already running. Let it finish, then try again.")
        }
        scan.scan()
        return CLIResponse(status: status())
    }

    private func statusResponse() -> CLIResponse {
        disk.refresh()
        var notes: [String] = []
        if !FullDiskAccess.isGranted {
            notes.append("Full Disk Access is off, so some folders aren't measured. "
                + "Turn it on in System Settings › Privacy & Security › Full Disk Access.")
        }
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        if let gap = SnapshotComparison(store: snapshots, since: weekAgo)?.freeSpaceGap,
           gap.isWorthAStatusNote(capacityBytes: disk.capacityBytes) {
            notes.append(gap.statusNote(days: 7))
        }
        return CLIResponse(notes: notes, status: status())
    }

    private func status() -> CLIStatus {
        var daysUntilFull: Double?
        var bytesPerDay: Double?
        let outlook: String
        switch disk.outlook {
        case .learning: outlook = "learning"
        case .filling(let days, let rate):
            outlook = "filling"
            daysUntilFull = days
            bytesPerDay = rate
        case .steady: outlook = "steady"
        case .gaining(let rate):
            outlook = "gaining"
            bytesPerDay = rate
        case .cleared: outlook = "cleared"
        case .swinging: outlook = "swinging"
        }
        return CLIStatus(
            freeBytes: disk.freeBytes, capacityBytes: disk.capacityBytes, purgeableBytes: disk.purgeableBytes,
            outlook: outlook, forecast: disk.forecastPhrase, daysUntilFull: daysUntilFull, bytesPerDay: bytesPerDay,
            lowOnSpace: disk.lowSpaceWarning != nil, scanning: scan.isScanning, lastScan: scan.finishedAt,
            fullDiskAccess: FullDiskAccess.isGranted, safeToClearBytes: scan.safeToClearBytes,
            lowestFreeBytesToday: disk.history.lowestFreeBytes(on: Date()), trashBytes: scan.trashBytes
        )
    }

    private func changes(days: Int) -> CLIResponse {
        let since = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        guard let comparison = SnapshotComparison(store: snapshots, since: since) else {
            return CLIResponse(notes: [
                "\(Brand.name) saves folder sizes after each scan and needs scans from two different days "
                    + "in that range to compare. Check back tomorrow, or try a longer --days."
            ])
        }
        var changes = CLIChanges(from: comparison.old, to: comparison.new)
        if let keepsChanging = KeepsChanging(store: snapshots, outlook: disk.outlook) {
            changes.keepsChanging = CLIKeepsChanging(
                since: keepsChanging.since, until: keepsChanging.until,
                folders: keepsChanging.folders.map(CLIFolderChurn.init)
            )
        }
        return CLIResponse(changes: changes)
    }

    /// The cleanup list, with what running programs are using in each entry that goes to the Trash.
    private func cleanupItems() -> [CLICleanupItem] {
        let trashable = scan.items.filter { if case .trash = $0.action { true } else { false } }
        let use = activeUse(trashable.flatMap(\.entries))
        return scan.items.map { item in
            var listed = CLICleanupItem(item)
            if case .trash = item.action {
                for index in listed.entries.indices { listed.entries[index].note(use) }
            }
            return listed
        }
    }

    /// What running programs are using among `entries`, checked now.
    private func activeUse(_ entries: [CleanupEntry]) -> ActiveUse {
        let result = scan.result
        return ActiveUse.check(entries, openFiles: .current(), home: scan.home) { result?.allocatedSize(of: $0) }
    }

    private func trash(_ targets: [String], confirmed: Bool, inactiveOnly: Bool) async -> CLIResponse {
        guard let result = scan.result else { return notScannedYet() }
        let entries: [CleanupEntry]
        let selections: [BuildSelection]
        do {
            (entries, selections) = try trashEntries(targets, result: result)
        } catch {
            return CLIResponse(error: error.message)
        }
        let picked = selections.isEmpty ? nil : selections.map(CLISelection.init)
        let preview = activeUse(entries)
        guard confirmed else {
            let shown = inactiveOnly ? preview.inactiveEntries(of: entries) : entries
            var report = CLITrashReport(
                confirmed: false, paths: shown.flatMap { [$0.path] + $0.companions },
                bytes: shown.reduce(0) { $0 + $1.bytes }, use: preview, inactiveOnly: inactiveOnly ? true : nil
            )
            report.selections = picked
            return CLIResponse(trash: report)
        }
        guard scan.activity == nil, !scan.isScanning else {
            return CLIResponse(error: "A scan or cleanup is already running. Let it finish, then try again.")
        }
        scan.activity = "Moving files to Trash…"
        defer { scan.activity = nil }
        let trasher = Trasher(home: scan.home)
        // Asked again now, since a program may have started since the preview. Trasher checks each
        // path once more as it moves it.
        let use = activeUse(entries)
        let moving = inactiveOnly ? use.inactiveEntries(of: entries) : entries
        // Comparing a copy of a folder with its original can take minutes, so it runs off the main thread.
        let report = await Task.detached(priority: .userInitiated) {
            // A picked part that was swapped or replaced by a link since it was checked stays.
            let changed = Set(selections.filter { !$0.isUnchanged() }.map(\.path))
            var report = trasher.trash(moving.filter { !changed.contains($0.path) })
            report.failed += changed.sorted().map { ($0, "It changed after it was checked. Left in place.") }
            return report
        }.value
        TrashHistory.record(report, trasher: trasher)
        scan.remove(Set(report.moved))
        disk.refresh()
        var trashed = CLITrashReport(
            confirmed: true, paths: report.moved, bytes: report.movedBytes,
            failed: report.failed.map { CLITrashFailure(path: $0.path, reason: $0.reason) }, use: use,
            inactiveOnly: inactiveOnly ? true : nil
        )
        trashed.selections = picked
        return CLIResponse(trash: trashed)
    }

    /// The cleanup entries `targets` name, and the parts of listed build folders, like .next/server,
    /// each checked on its own every time.
    private func trashEntries(
        _ targets: [String], result: ScanResult
    ) throws(CLIUsageError) -> ([CleanupEntry], [BuildSelection]) {
        var selections: [BuildSelection] = []
        var listed: [String] = []
        for target in targets {
            let selection = try BuildSelection.select(
                target, in: scan.items, home: scan.home, size: { result.allocatedSize(of: $0) }
            )
            if let selection { selections.append(selection) } else { listed.append(target) }
        }
        let fromList = listed.isEmpty ? [] : try CLITrashTargets.entries(for: listed, in: scan.items, home: scan.home)
        return (fromList + selections.map(\.entry), selections)
    }

    private func undo() -> CLIResponse {
        guard scan.activity == nil, !scan.isScanning else {
            return CLIResponse(error: "A scan or cleanup is already running. Let it finish, then try again.")
        }
        scan.activity = "Restoring files…"
        defer { scan.activity = nil }
        guard let (report, failed) = TrashHistory.undo() else {
            return CLIResponse(error: "Nothing to undo. Only the last trash run since \(Brand.name) opened "
                + "can be undone.")
        }
        let failedPaths = Set(failed.map(\.path))
        let putBack = report.moved.filter { !failedPaths.contains($0) }
        disk.refresh()
        scan.activity = nil
        scan.scan()
        return CLIResponse(undo: CLIUndoReport(
            paths: putBack, bytes: putBack.reduce(0) { $0 + (report.movedSizes[$1] ?? 0) },
            failed: failed.map { CLITrashFailure(path: $0.path, reason: $0.reason) }
        ))
    }

    private func notScannedYet() -> CLIResponse {
        CLIResponse(error: scan.isScanning
            ? "The first scan is still running. Try again when it's done, or run: diskforecast scan --wait"
            : "Nothing's been measured yet. Run: diskforecast scan --wait")
    }
}
