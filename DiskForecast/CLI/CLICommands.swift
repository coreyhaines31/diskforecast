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
            return cleanup(request.cleanupQuery)
        case .scan:
            return startScan()
        case .trash:
            return await trash(request.targets ?? [], confirmed: request.confirmed ?? false)
        case .undo:
            return undo()
        case .open:
            if let window = request.window { open(window) }
            return CLIResponse()
        }
    }

    /// The whole cleanup list, or with a query, just the part asked for.
    private func cleanup(_ query: CLICleanupQuery?) -> CLIResponse {
        guard scan.result != nil else { return notScannedYet() }
        var notes: [String] = []
        if scan.isScanning { notes.append("A new scan is running. This list is from the last one.") }
        guard let query else { return CLIResponse(notes: notes, cleanup: scan.items.map(CLICleanupItem.init)) }
        // Only looked up when it's needed: every candidate on a page, or all of them for --eligible.
        var openFiles: OpenFiles?
        let inUse = { (path: String) -> String? in
            let current = openFiles ?? OpenFiles.current()
            openFiles = current
            return Trasher.busy([CleanupEntry(path: path, bytes: 0)], openFiles: current).keys.first
        }
        do {
            let report = try CLICleanupReport(
                items: scan.items, query: query, home: scan.home, scannedAt: scan.finishedAt,
                scanning: scan.isScanning, inUse: inUse
            )
            return CLIResponse(notes: notes, cleanupReport: report)
        } catch {
            return CLIResponse(error: error.message)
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

    private func trash(_ targets: [String], confirmed: Bool) async -> CLIResponse {
        guard scan.result != nil else { return notScannedYet() }
        let entries: [CleanupEntry]
        do {
            entries = try CLITrashTargets.entries(for: targets, in: scan.items, home: scan.home)
        } catch {
            return CLIResponse(error: error.message)
        }
        let total = entries.reduce(0) { $0 + $1.bytes }
        guard confirmed else {
            return CLIResponse(trash: CLITrashReport(
                confirmed: false, paths: entries.flatMap { [$0.path] + $0.companions }, bytes: total
            ))
        }
        guard scan.activity == nil, !scan.isScanning else {
            return CLIResponse(error: "A scan or cleanup is already running. Let it finish, then try again.")
        }
        scan.activity = "Moving files to Trash…"
        defer { scan.activity = nil }
        let trasher = Trasher(home: scan.home)
        // Comparing a copy of a folder with its original can take minutes, so it runs off the main thread.
        let report = await Task.detached(priority: .userInitiated) { trasher.trash(entries) }.value
        TrashHistory.record(report, trasher: trasher)
        scan.remove(Set(report.moved))
        disk.refresh()
        return CLIResponse(trash: CLITrashReport(
            confirmed: true, paths: report.moved, bytes: report.movedBytes,
            failed: report.failed.map { CLITrashFailure(path: $0.path, reason: $0.reason) }
        ))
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
