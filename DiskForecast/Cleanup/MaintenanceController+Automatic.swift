import AppKit
import DiskForecastCore

extension MaintenanceController {
    func scheduleIfDue() {
        let last = UserDefaults.standard.object(forKey: MaintenancePreferences.lastRunKey) as? Date
        let selected = MaintenancePreferences.selectedCategories
        guard AutomaticMaintenance.isDue(
            enabled: UserDefaults.standard.bool(forKey: MaintenancePreferences.automaticEnabledKey),
            selected: selected, scannedAt: scan.finishedAt, lastRun: last,
            isInactiveAndPluggedIn: !NSApp.isActive && !PowerSource.isOnBattery
        ) else { return }
        let entries = AutomaticMaintenance.candidates(in: scan.items, selected: selected)
        UserDefaults.standard.set(Date(), forKey: MaintenancePreferences.lastRunKey)
        guard !entries.isEmpty else {
            _ = recordRun(Trasher.Report(), skipped: 0)
            return
        }
        isRunning = true
        scan.activity = "Checking scheduled maintenance…"
        Task { await runAutomatic(entries, selected: selected) }
    }

    private func runAutomatic(_ entries: [CleanupEntry], selected: Set<String>) async {
        defer {
            isRunning = false
            scan.activity = nil
            disk.refresh()
            scan.measureTrash()
        }
        var combined = Trasher.Report()
        var skipped = 0
        guard var recordID = recordRun(combined, skipped: 0) else { return }
        let idleDays = MaintenancePreferences.idleDays
        let trasher = Trasher(home: scan.home)
        let deadline = Date().addingTimeInterval(60)
        for (index, entry) in entries.enumerated() {
            guard UserDefaults.standard.bool(forKey: MaintenancePreferences.automaticEnabledKey),
                  selected == MaintenancePreferences.selectedCategories,
                  idleDays == MaintenancePreferences.idleDays, Date() < deadline else {
                skipped += entries.count - index
                _ = recordRun(combined, skipped: skipped, id: recordID)
                break
            }
            scan.activity = "Scheduled maintenance: checking \(index + 1) of \(entries.count)…"
            let result = await Task.detached(priority: .background) {
                guard AutomaticMaintenance.hasBeenIdle(entry.path, days: idleDays) else {
                    return nil as Trasher.Report?
                }
                return trasher.trash([entry], idleDays: idleDays)
            }.value
            if let result {
                combined.moved += result.moved
                combined.movedBytes += result.movedBytes
                combined.failed += result.failed
                combined.inTrash.merge(result.inTrash) { _, new in new }
                combined.movedSizes.merge(result.movedSizes) { _, new in new }
                combined.diskFull = combined.diskFull || result.diskFull
                scan.remove(Set(result.moved))
                if !combined.moved.isEmpty { TrashHistory.record(combined, trasher: trasher) }
            } else {
                skipped += 1
            }
            guard let updated = recordRun(combined, skipped: skipped, id: recordID) else { return }
            recordID = updated
            if combined.diskFull { break }
        }
        note = combined.moved.isEmpty ? "Scheduled maintenance left everything in place. See History for details."
            : "Moved \(Bytes.format(combined.movedBytes)) to Trash. Empty it when you're ready to recover the space."
    }
}
