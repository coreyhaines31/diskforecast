import AppKit
import SwiftUI
import UserNotifications

struct NotificationPermissionView: View {
    @State private var status: UNAuthorizationStatus?

    var body: some View {
        Group {
            if status == .notDetermined {
                Button("Allow Notifications…") {
                    Task {
                        let center = UNUserNotificationCenter.current()
                        _ = try? await center.requestAuthorization(options: [.alert, .sound])
                        await refresh()
                    }
                }
            } else if status == .denied {
                Text("Notifications are blocked in macOS. Allow Disk Forecast in System Settings › Notifications.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Open Notification Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
        }
        .task { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await refresh() }
        }
    }

    private func refresh() async {
        status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }
}
