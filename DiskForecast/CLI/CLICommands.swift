import DiskForecastCore
import Foundation

/// Carries out what the `diskforecast` command asks for, from the same data the menu shows.
@MainActor
final class CLICommands {
    private let disk: DiskStatus
    private let scan: ScanModel
    private let snapshots: FolderSnapshotStore
    private let open: (CLIRequest.Window) -> Void
    /// What each trash run from the command moved, so a later `diskforecast purge` can name it.
    private let batches: TrashBatchStore
    /// The refusal while a scan or cleanup is running, which a script can retry later.
    private static let busy = CLIResponse(
        error: "A scan or cleanup is already running. Let it finish, then try again.", busy: true
    )

    init(
        disk: DiskStatus, scan: ScanModel, snapshots: FolderSnapshotStore,
        batches: TrashBatchStore = TrashBatchStore(folder: AppDelegate.supportFolder.appending(path: "Trash Batches")),
        open: @escaping (CLIRequest.Window) -> Void
    ) {
        self.disk = disk
        self.scan = scan
        self.snapshots = snapshots
        self.batches = batches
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
            return cleanup(request.cleanupQuery)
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
            request.window.map(open)
            return CLIResponse()
        case .cancelScan:
            return cancelScan()
        case .refresh:
            return await refresh(request.targets ?? [])
        case .purge:
            return await purge(request.batch ?? "", confirmed: request.confirmed ?? false)
        }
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

    /// The cleanup list, with what running programs are using in each entry that goes to the Trash.
    private func cleanupItems() -> [CLICleanupItem] {
        let trashable = scan.items.filter { if case .trash = $0.action { true } else { false } }
        let use = activeUse(trashable.flatMap(\.entries))
        let measuredAt = scan.entryMeasuredAt
        return scan.items.map { item in
            var listed = CLICleanupItem(item, measuredAt: measuredAt)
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
            return Self.busy
        }
        scan.activity = "Moving files to Trash…"
        defer { scan.activity = nil }
        let trasher = Trasher(home: scan.home)
        // Asked again now, since a program may have started since the preview. Trasher checks each
        // path once more as it moves it.
        let use = activeUse(entries)
        let moving = inactiveOnly ? use.inactiveEntries(of: entries) : entries
        disk.refresh()
        let before = disk.freeBytes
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
        var response = trashed(report, freeBefore: before, use: use, inactiveOnly: inactiveOnly)
        response.trash?.selections = picked
        return response
    }

    /// What a trash run moved, recorded as a batch so `diskforecast purge` can name it later.
    private func trashed(
        _ report: Trasher.Report, freeBefore before: Int64, use: ActiveUse, inactiveOnly: Bool
    ) -> CLIResponse {
        var notes: [String] = []
        let batch = TrashBatch(report: report, trashFolder: TrashBin(home: scan.home).folder)
        if let batch {
            do {
                try batches.save(batch)
            } catch {
                notes.append("Couldn't record this batch, so it can't be purged by name: \(error.localizedDescription)")
            }
        }
        if report.diskFull {
            notes.append("The disk is too full to move anything more to the Trash. Purge a batch already in the "
                + "Trash with diskforecast purge, or ask the user: deleting outright instead is their decision, "
                + "made in \(Brand.name)'s Cleanup window.")
        }
        var trashed = CLITrashReport(
            confirmed: true, paths: report.moved, bytes: report.movedBytes,
            failed: report.failed.map { CLITrashFailure(path: $0.path, reason: $0.reason) }, use: use,
            inactiveOnly: inactiveOnly ? true : nil
        )
        trashed.batch = batch?.id
        trashed.items = report.moved.compactMap { path in
            report.inTrash[path].map { CLITrashedItem(path: path, trashPath: $0, bytes: report.movedSizes[path] ?? 0) }
        }
        trashed.measuredFreedBytes = FreedSpace(estimate: nil, before: before, after: disk.freeBytes).gained
        trashed.diskFull = report.diskFull ? true : nil
        return CLIResponse(notes: notes, trash: trashed)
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
            return Self.busy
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

// Purging, kept out of the class body so it stays short; same file, so it shares the private state.
extension CLICommands {
    /// Deletes one trash batch from the Trash for good, or says what it would delete. Only the
    /// batch's own items go, and only when every one is still exactly what was moved.
    private func purge(_ id: String, confirmed: Bool) async -> CLIResponse {
        guard let batch = batches.load(id) else {
            return CLIResponse(error: "There's no trash batch \(id). Batches are kept for \(TrashBatchStore.keptDays) "
                + "days, and one that was purged is gone.")
        }
        let trashFolder = TrashBin(home: scan.home).folder
        let check = TrashPurge(batch: batch, trashFolder: trashFolder)
        let preview = CLIPurgeReport(preview: check)
        guard check.isUnchanged else {
            return CLIResponse(error: "Batch \(id) has changed since it was moved to the Trash, so nothing was "
                + "deleted. See each item's status, then empty the Trash from \(Brand.name) if you still want it gone.",
                purge: preview)
        }
        guard confirmed else { return CLIResponse(purge: preview) }
        guard scan.activity == nil, !scan.isScanning else {
            return Self.busy
        }
        scan.activity = "Deleting \(Bytes.format(check.estimatedBytes)) from the Trash…"
        defer { scan.activity = nil }
        disk.refresh()
        let before = disk.freeBytes
        let report = await Task.detached(priority: .userInitiated) { check.run(trashFolder: trashFolder) }.value
        let deleted = Set(report.moved)
        var remaining = batch
        remaining.items.removeAll { deleted.contains($0.trashPath) }
        if remaining.items.isEmpty { batches.remove(id) } else { try? batches.save(remaining) }
        disk.refresh()
        scan.measureTrash()
        let freed = FreedSpace(estimate: report.movedBytes, before: before, after: disk.freeBytes)
        var result = preview
        result.confirmed = true
        result.deletedBytes = report.movedBytes
        result.measuredFreedBytes = freed.gained
        result.freeBytesBefore = before
        result.freeBytesAfter = disk.freeBytes
        result.failed = report.failed.map { CLITrashFailure(path: $0.path, reason: $0.reason) }
        return CLIResponse(notes: freed.fellShort ? [freed.summary] : [], purge: result)
    }
}

// Answering cleanup, kept out of the class body so it stays short; same file, so it shares the private state.
extension CLICommands {
    /// The whole cleanup list, or with a query, just the part asked for.
    private func cleanup(_ query: CLICleanupQuery?) -> CLIResponse {
        guard scan.result != nil else { return notScannedYet() }
        var notes: [String] = []
        if scan.isScanning { notes.append("A new scan is running. This list is from the last one.") }
        if let note = staleNote() { notes.append(note) }
        guard let query else { return CLIResponse(notes: notes, cleanup: cleanupItems()) }
        // Only looked up when it's needed: every candidate on a page, or all of them for --eligible.
        // Checked the way trash previews are, companions and all, so --eligible means what trash
        // could move now.
        var openFiles: OpenFiles?
        let (result, home) = (scan.result, scan.home)
        let inUse = { (entry: CleanupEntry) -> String? in
            let current = openFiles ?? OpenFiles.current()
            openFiles = current
            let use = ActiveUse.check([entry], openFiles: current, home: home) { result?.allocatedSize(of: $0) }
            return use.blocked.first?.programs.first?.name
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
}

// Scanning, kept out of the class body so it stays short; same file, so it shares the private state.
extension CLICommands {
    /// Stops the running scan, keeping the last complete one.
    private func cancelScan() -> CLIResponse {
        let note = scan.cancelScan()
            ? "Stopped the scan. Nothing it measured was saved; the last complete scan still stands."
            : "No scan is running."
        return CLIResponse(notes: [note], status: status(), scan: reportedJob())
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
}
