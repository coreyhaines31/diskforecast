import AppKit
import DiskForecastCore
import UserNotifications

/// Warns with a notification before the disk fills, since the menu only says so when it's open.
/// Clicking the notification opens Cleanup.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private let disk: DiskStatus
    private let scan: ScanModel
    private let snapshots: FolderSnapshotStore
    var openCleanup: () -> Void = {}
    var openAgent: () -> Void = {}
    var openMaintenance: () -> Void = {}
    var maintenanceResponse: (String, String) -> Void = { _, _ in }
    /// The critical floor free space was last seen under, -1 before the first reading, so the
    /// timeline file is only read when that changes.
    private var floorSeen: Int64 = -1

    init(disk: DiskStatus, scan: ScanModel, snapshots: FolderSnapshotStore) {
        self.disk = disk
        self.scan = scan
        self.snapshots = snapshots
        super.init()
        UNUserNotificationCenter.current().delegate = self
        let actions = [
            UNNotificationAction(identifier: "review", title: "Review Cleanup", options: .foreground),
            UNNotificationAction(identifier: "weekend", title: "This Weekend", options: []),
            UNNotificationAction(identifier: "dismiss", title: "Dismiss This Suggestion", options: [])
        ]
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: "maintenance", actions: actions,
                                   intentIdentifiers: [], options: .customDismissAction)
        ])
    }

    /// Sends an alert if one is due: a disk filling within minutes first, then one nearly out of
    /// space, then the daily alert.
    /// Cheap enough to call on every free-space reading.
    func check() {
        #if DEBUG
        if DemoMode.isOn { return }
        #endif
        guard disk.capacityBytes > 0 else { return }
        recordCriticalCrossing()
        guard Preferences.notifiesBeforeFull else { return }
        if let warning = FastFill.due(readings: disk.recentReadings, lastSent: Preferences.lastFastFillAlert) {
            // It already says space is low, so the daily alert waits a day rather than following a minute later.
            Preferences.lastFastFillAlert = Date()
            Preferences.lastDiskAlert = Date()
            // It names what's left too, so the floor it's already under doesn't get its own alert.
            Preferences.lastCriticalFloor = CriticalSpace.floor(under: disk.freeBytes) ?? Preferences.lastCriticalFloor
            send(warning.message(trashBytes: scan.trashBytes), identifier: "fastFill")
            return
        }
        let critical = CriticalSpace.decide(freeBytes: disk.freeBytes, lastFloor: Preferences.lastCriticalFloor)
        if critical.remembered != Preferences.lastCriticalFloor { Preferences.lastCriticalFloor = critical.remembered }
        if critical.alert != nil {
            Preferences.lastDiskAlert = Date()
            send(
                CriticalSpace.message(freeBytes: disk.freeBytes, trashBytes: scan.trashBytes), identifier: "critical"
            )
            return
        }
        guard let alert = DiskAlert.due(
            outlook: disk.outlook, freeBytes: disk.freeBytes, capacityBytes: disk.capacityBytes,
            lastSent: Preferences.lastDiskAlert
        ) else { return }
        Preferences.lastDiskAlert = Date()
        let message = alert.message(
            outlook: disk.outlook, freeBytes: disk.freeBytes,
            grewMost: SnapshotComparison.grewMostThisWeek(in: snapshots), trashBytes: scan.trashBytes
        )
        send(message, identifier: alert.rawValue)
    }

    /// Keeps a reading on the timeline each time free space crosses a critical floor, alert or not.
    private func recordCriticalCrossing() {
        let floor = CriticalSpace.floor(under: disk.freeBytes) ?? 0
        guard floor != floorSeen else { return }
        floorSeen = floor
        let free = disk.freeBytes
        AppDelegate.timeline.update { $0.recordFreeSpace(free, at: Date()) }
    }

    /// A repeat with the same identifier replaces the earlier banner instead of stacking.
    private func send(_ message: (title: String, body: String), identifier: String) {
        let content = UNMutableNotificationContent()
        content.title = message.title
        content.body = message.body
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted { center.add(request) }
        }
    }

    func sendAgentResult(_ result: String) {
        send(("Low-space rule", result), identifier: "agent")
    }

    func sendMaintenance(_ reminder: MaintenanceReminder, delivered: @escaping @MainActor () -> Void) {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.categoryIdentifier = "maintenance"
        content.userInfo = ["opportunity": reminder.key]
        let request = UNNotificationRequest(identifier: "maintenance", content: content, trigger: nil)
        Task {
            let center = UNUserNotificationCenter.current()
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
            do {
                try await center.add(request)
                delivered()
            } catch { return }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        let category = response.notification.request.content.categoryIdentifier
        let key = response.notification.request.content.userInfo["opportunity"] as? String ?? ""
        let action = response.actionIdentifier
        let identifier = response.notification.request.identifier
        await MainActor.run {
            if identifier == "agent" {
                openAgent()
            } else if category == "maintenance" {
                if action == UNNotificationDismissActionIdentifier || action == "dismiss" {
                    maintenanceResponse("dismiss", key)
                } else if action == "weekend" {
                    maintenanceResponse("weekend", key)
                } else {
                    openMaintenance()
                }
            } else {
                openCleanup()
            }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
