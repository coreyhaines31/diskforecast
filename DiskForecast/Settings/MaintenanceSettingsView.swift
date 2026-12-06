import AppKit
import SwiftUI

struct MaintenanceSettingsView: View {
    let maintenance: MaintenanceController
    let openPlan: () -> Void
    @AppStorage(MaintenancePreferences.headroomEnabledKey) private var headroomEnabled = true
    @AppStorage(MaintenancePreferences.targetGBKey) private var targetGB = 50
    @AppStorage(MaintenancePreferences.trashEnabledKey) private var trashEnabled = true
    @AppStorage(MaintenancePreferences.trashGBKey) private var trashGB = 10
    @AppStorage(MaintenancePreferences.weeklyEnabledKey) private var weeklyEnabled = true

    var body: some View {
        Form {
            Section {
                Toggle("Remind me before I cross my free-space target", isOn: $headroomEnabled)
                Stepper("Keep at least \(targetGB) GB free", value: $targetGB, in: 5...1_000, step: 5)
                if maintenance.disk.capacityBytes > 0,
                   MaintenancePreferences.targetBytes >= maintenance.disk.capacityBytes {
                    Text("Choose a target smaller than your disk.").foregroundStyle(.orange)
                }
                Toggle("Remind me when Trash gets large", isOn: $trashEnabled)
                Picker("Trash reminder", selection: $trashGB) {
                    ForEach([5, 10, 20, 50, 100], id: \.self) { Text("\($0) GB or more").tag($0) }
                }
                .disabled(!trashEnabled)
                Toggle("Weekly check-in when there's something useful", isOn: $weeklyEnabled)
                Button("Review My Cleanup Plan…", action: openPlan)
                NotificationPermissionView()
            } header: {
                Text("Stay ahead")
            } footer: {
                Text("A target reminder gives you up to a week's notice. Maintenance sends at most one prompt a day "
                     + "and remembers dismissals. Urgent low-space warnings stay separate in General.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            AutomaticMaintenanceSettings(maintenance: maintenance)
            Section {
                Text("Finder can permanently remove items after 30 days in Trash. To choose that policy, open "
                     + "Finder › Settings › Advanced and select ‘Remove items from the Trash after 30 days.’")
                    .font(.callout)
                Button("Open Finder") { TrashFlow.openTrash() }
            } header: {
                Text("Recover the space")
            } footer: {
                Text("Moving files to Trash doesn't free disk space. Disk Forecast never empties Trash automatically.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(height: 640)
    }
}
