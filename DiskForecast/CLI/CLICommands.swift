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
        var response = await respond(to: request)
        if request.action != .open {
            response.freshness = CLIFreshness(measuredAt: scan.finishedAt, scanning: scan.isScanning)
        }
        return response
    }

    private func respond(to request: CLIRequest) async -> CLIResponse {
        switch request.action {
        case .status:
            return statusResponse()
        case .changes:
            return changes(days: request.days ?? 7)
        case .cleanup:
            return cleanup()
        case .scan:
            return startScan()
        case .trash:
            return await trash(request.targets ?? [], confirmed: request.confirmed ?? false)
        case .undo:
            return undo()
        case .open:
            if let window = request.window { open(window) }
            return CLIResponse()
        case .cancelScan:
            let cancelled = scan.cancelScan()
            return CLIResponse(
                notes: [cancelled
                    ? "Stopped the scan. Nothing it measured was saved; the last complete scan still stands."
                    : "No scan is running."],
                status: status(), scan: reportedJob()
            )
        case .refresh:
            return await refresh(request.targets ?? [])
        }
    }

    private func cleanup() -> CLIResponse {
        guard scan.result != nil else { return notScannedYet() }
        var notes: [String] = []
        if scan.isScanning { notes.append("A new scan is running. This list is from the last one.") }
        if let note = staleNote() { notes.append(note) }
        let measuredAt = scan.entryMeasuredAt
        return CLIResponse(notes: notes, cleanup: scan.items.map { CLICleanupItem($0, measuredAt: measuredAt) })
    }

    /// Starts a scan, or joins the one already running when it was asked for too. Joining an
    /// automatic one restarts it at full speed, under a new job ID.
    private func startScan() -> CLIResponse {
        guard scan.activity == nil else {
            return CLIResponse(error: "A cleanup is already running. Let it finish, then try again.", busy: true)
        }
        let running = scan.isScanning ? scan.job?.id : nil
        scan.scan()
        var job = reportedJob()
        let joined = running != nil && running == job?.id
        job?.attached = joined
        return CLIResponse(status: status(), scan: job)
    }

    private func reportedJob() -> CLIScanJob? {
        scan.job?.reported(pendingFolders: scan.pendingFolders.count)
    }

    private func refresh(_ targets: [String]) async -> CLIResponse {
        guard scan.result != nil else { return notScannedYet() }
        guard scan.activity == nil else {
            return CLIResponse(error: "A cleanup is already running. Let it finish, then try again.", busy: true)
        }
        do {
            let items = try await scan.refresh(targets)
            disk.refresh()
            let measuredAt = scan.entryMeasuredAt
            return CLIResponse(
                notes: ["Measured these again just now. The rest of the list is from the last scan."],
                cleanup: items.map { CLICleanupItem($0, measuredAt: measuredAt) }
            )
        } catch {
            return CLIResponse(error: error.message)
        }
    }

    /// Says so when the cleanup list is from a scan more than 12 hours old.
    private func staleNote() -> String? {
        let freshness = CLIFreshness(measuredAt: scan.finishedAt, scanning: scan.isScanning)
        guard freshness.isStale, !scan.isScanning, let measuredAt = scan.finishedAt else { return nil }
        return "This list is from a scan \(measuredAt.formatted(.relative(presentation: .named))). Measure again "
            + "with: diskforecast scan --wait, or just what you'll clear with: diskforecast scan <id>"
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
        return CLIResponse(notes: notes, status: status(), scan: reportedJob())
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
            return CLIResponse(
                error: "A scan or cleanup is already running. Let it finish, then try again.", busy: true
            )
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
            return CLIResponse(
                error: "A scan or cleanup is already running. Let it finish, then try again.", busy: true
            )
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
