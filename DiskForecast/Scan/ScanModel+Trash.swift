import DiskForecastCore
import Foundation

// Keeping the Trash's size current when Finder, the trash command, or another app changes it.
extension ScanModel {
    /// Measures the Trash when someone is about to look at it and the last measurement is out of
    /// date, failed, or more than a few seconds old, without a whole scan.
    func measureTrashIfNeeded() {
        guard trash.needsMeasuring(now: Date(), freshFor: 10) else { return }
        measureTrash()
    }

    /// Measures the Trash if it's out of date and waits, up to `timeout`, for a current size. Returns
    /// the size only when it's current: nil when it couldn't be read or is still being measured.
    func currentTrashBytes(timeout: TimeInterval = 20) async -> Int64? {
        let deadline = Date().addingTimeInterval(timeout)
        var measured = false
        while Date() < deadline {
            if trash.isCurrent, !trash.measuring { return trash.bytes }
            if measured, trash.state == .unreadable { return nil }
            // A move still going on: wait for it to stop, as the watcher does, rather than measure mid-move.
            let wait = trash.measuring ? 0.1 : (trash.dueAt?.timeIntervalSinceNow ?? 0)
            if wait > 0 {
                try? await Task.sleep(for: .seconds(min(wait, deadline.timeIntervalSinceNow)))
                continue
            }
            measured = true
            await refreshTrash()
        }
        return nil
    }

    /// Starts watching the Trash folder, once it can be read.
    func watchTrash() {
        guard trashWatcher == nil, trash.state != .unreadable else { return }
        #if DEBUG
        if DemoMode.isOn { return }
        #endif
        trashWatcher = TrashWatcher(folder: TrashBin(home: home).folder) { [weak self] in
            Task { @MainActor in self?.trashChanged() }
        }
    }

    private func trashChanged() {
        trash.noteChange(at: Date())
        onChange?()
        scheduleTrashMeasurement()
        // The folder itself was replaced, so watch the new one after the next measurement.
        if trashWatcher?.isCancelled == true { trashWatcher = nil }
    }

    /// Measures once changes have stopped for a moment, replacing any wait already set, so many
    /// changes during a large move add up to one measurement.
    func scheduleTrashMeasurement() {
        trashMeasureTask?.cancel()
        guard let due = trash.dueAt else { return }
        trashMeasureTask = Task { [weak self] in
            let wait = due.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            guard !Task.isCancelled, let self, let due = trash.dueAt, due <= Date() else { return }
            await refreshTrash()
        }
    }
}
