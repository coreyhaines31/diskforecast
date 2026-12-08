import DiskForecastCore
import Foundation

// Purging, kept out of CLICommands.swift so it stays within the lint limits.
extension CLICommands {
    /// Deletes one trash batch from the Trash for good, or says what it would delete. Only the
    /// batch's own items go, and only when every one is still exactly what was moved.
    func purge(_ id: String, confirmed: Bool) async -> CLIResponse {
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
        let measuredBefore = Date()
        let report = await Task.detached(priority: .userInitiated) { check.run(trashFolder: trashFolder) }.value
        let deleted = Set(report.moved)
        var remaining = batch
        remaining.items.removeAll { deleted.contains($0.trashPath) }
        if remaining.items.isEmpty { batches.remove(id) } else { try? batches.save(remaining) }
        let (after, settled) = await disk.freeBytesAfter(removing: report.movedBytes, before: before)
        let measuredAfter = Date()
        let pending = await scan.measureTrashNow()
        let reclaim = CLIReclaimStep(
            phase: .purge, estimatedBytes: check.estimatedBytes,
            blockedBytes: max(0, check.estimatedBytes - report.movedBytes), removedBytes: report.movedBytes,
            freeBytesBefore: before, freeBytesAfter: after, measuredBefore: measuredBefore,
            measuredAfter: measuredAfter, pendingTrashBytes: pending, settled: settled
        )
        let freed = FreedSpace(estimate: report.movedBytes, before: before, after: after)
        disk.recordRecovered(reclaim.recoveredBytes)
        if !report.moved.isEmpty {
            AppDelegate.timeline.update {
                $0.recordCleanup(reclaim, source: "cli", batch: id, items: report.moved.count)
            }
        }
        var result = preview
        result.confirmed = true
        result.deletedBytes = report.movedBytes
        result.measuredFreedBytes = freed.gained
        result.freeBytesBefore = before
        result.freeBytesAfter = after
        result.failed = report.failed.map { CLITrashFailure(path: $0.path, reason: $0.reason) }
        result.reclaim = reclaim
        return CLIResponse(notes: freed.fellShort ? [freed.summary] : [], purge: result)
    }
}
