import AppKit
import DiskForecastCore
import Observation

@MainActor
@Observable
final class MaintenanceController {
    let disk: DiskStatus
    let scan: ScanModel
    let snapshots: FolderSnapshotStore
    let notifier: Notifier
    let historyFile: URL
    var reminderState: MaintenanceReminder.State {
        didSet { saveReminderState() }
    }
    private(set) var runs: [MaintenanceRun]
    private(set) var isRefreshing = false
    var isRunning = false
    var note: String?
    private var lastAttempt: Date?

    init(disk: DiskStatus, scan: ScanModel, snapshots: FolderSnapshotStore, notifier: Notifier, folder: URL) {
        self.disk = disk
        self.scan = scan
        self.snapshots = snapshots
        self.notifier = notifier
        historyFile = folder.appending(path: "maintenance.json")
        runs = MaintenanceRun.load(from: historyFile)
        if let data = UserDefaults.standard.data(forKey: MaintenancePreferences.reminderStateKey),
           let state = try? JSONDecoder().decode(MaintenanceReminder.State.self, from: data) {
            reminderState = state
        } else {
            reminderState = MaintenanceReminder.State()
        }
        saveReminderState()
    }

    var plan: CleanupPlan {
        let recent = scan.finishedAt.map { Date().timeIntervalSince($0) <= 36 * 3_600 } == true
        let trashRecent = scan.trashMeasuredAt.map { Date().timeIntervalSince($0) <= 3_600 } == true
        return CleanupPlan(
            freeBytes: disk.freeBytes, capacityBytes: disk.capacityBytes,
            targetBytes: MaintenancePreferences.targetBytes, outlook: disk.outlook,
            trashBytes: trashRecent ? scan.trashBytes : nil, items: recent ? scan.items : []
        )
    }

    func check() {
        #if DEBUG
        if DemoMode.isOn { return }
        #endif
        guard !isRefreshing, !isRunning, !scan.isScanning, scan.activity == nil,
              scan.pendingFolders.isEmpty, scan.finishedAt != nil, disk.capacityBytes > 0 else { return }
        scheduleIfDue()
        guard !isRunning,
              lastAttempt.map({ Date().timeIntervalSince($0) < 3_600 }) != true,
              Preferences.lastDiskAlert.map({ Date().timeIntervalSince($0) < 86_400 }) != true,
              let reminder = currentReminder else { return }
        lastAttempt = Date()
        notifier.sendMaintenance(reminder) { [weak self] in
            self?.reminderState.record(reminder)
        }
    }

    var currentReminder: MaintenanceReminder? {
        MaintenanceReminder.due(
            plan: plan, state: reminderState,
            headroomEnabled: UserDefaults.standard.bool(forKey: MaintenancePreferences.headroomEnabledKey),
            trashThreshold: MaintenancePreferences.trashThreshold,
            weeklyEnabled: UserDefaults.standard.bool(forKey: MaintenancePreferences.weeklyEnabledKey),
            growth: SnapshotComparison.grewMostThisWeek(in: snapshots)
        )
    }

    func respond(action: String, key: String) {
        if action == "weekend" {
            snooze()
        } else if action == "dismiss" {
            reminderState.dismiss(key: key)
        }
    }

    func snooze() {
        reminderState.snoozedUntil = MaintenanceReminder.nextWeekend()
    }

    func dismissPlan() {
        if let reminder = currentReminder {
            reminderState.dismiss(key: reminder.key)
        }
        // Also silence the exact opportunities already shown in a delivered notification.
        if let reminder = MaintenanceReminder.headroom(plan) { reminderState.dismiss(key: reminder.key) }
        if let threshold = MaintenancePreferences.trashThreshold,
           let reminder = MaintenanceReminder.trash(plan, threshold: threshold) {
            reminderState.dismiss(key: reminder.key)
        }
        reminderState.snoozedUntil = Date().addingTimeInterval(7 * 86_400)
    }

    @discardableResult
    func refresh() async -> Bool {
        guard !isRefreshing, !isRunning else { return false }
        isRefreshing = true
        defer { isRefreshing = false }
        note = nil
        let complete = await scan.refreshForMaintenance()
        disk.refresh()
        if !complete {
            note = "The scan isn't ready. Let it finish, allow any pending access requests, then try again."
        }
        return complete
    }

    func reviewCleanup() {
        Task {
            guard await refresh() else { return }
            let fresh = plan
            TrashFlow.confirmAndTrash(fresh.entries, summary: fresh.items, scan: scan, disk: disk)
        }
    }

    private func saveReminderState() {
        if let data = try? JSONEncoder().encode(reminderState) {
            UserDefaults.standard.set(data, forKey: MaintenancePreferences.reminderStateKey)
        }
    }

    func recordRun(_ report: Trasher.Report, skipped: Int, id: UUID? = nil) -> UUID? {
        let run = MaintenanceRun(report: report, skipped: skipped)
        let previous = id.map { old in runs.filter { $0.id != old } } ?? runs
        let updated = Array(([run] + previous).prefix(30))
        do {
            try MaintenanceRun.save(updated, to: historyFile)
            runs = updated
            return run.id
        } catch {
            note = "Maintenance stopped because its history couldn't be saved: \(error.localizedDescription)"
            return nil
        }
    }
}
