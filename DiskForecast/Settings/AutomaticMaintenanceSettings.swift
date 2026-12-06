import AppKit
import DiskForecastCore
import SwiftUI

struct AutomaticMaintenanceSettings: View {
    let maintenance: MaintenanceController
    @AppStorage(MaintenancePreferences.automaticEnabledKey) private var enabled = false
    @AppStorage(MaintenancePreferences.idleDaysKey) private var idleDays = 7
    @State private var selected = MaintenancePreferences.selectedCategories
    @State private var checking = false
    @State private var preview: String?

    var body: some View {
        Section {
            ForEach(AutomaticMaintenance.categories, id: \.id) { category in
                Toggle(category.title, isOn: binding(for: category.id, title: category.title))
            }
            Picker("Nothing changed for", selection: $idleDays) {
                ForEach([7, 14, 30, 60, 90], id: \.self) { Text("\($0) days").tag($0) }
            }
            Toggle("Move eligible files to Trash weekly", isOn: Binding(
                get: { enabled }, set: { wanted in
                    if wanted { prepareToEnable() } else { enabled = false }
                }
            ))
            .disabled(selected.isEmpty)
            HStack {
                Button("Preview Eligible Files…") { Task { await previewFiles() } }
                    .disabled(selected.isEmpty || maintenance.scan.activity != nil)
                if checking { ProgressView().controlSize(.small) }
            }
            if let preview { Text(preview).font(.caption).foregroundStyle(.secondary) }
            if enabled,
               let last = UserDefaults.standard.object(forKey: MaintenancePreferences.lastRunKey) as? Date {
                let next = last.addingTimeInterval(7 * 86_400).formatted(date: .abbreviated, time: .omitted)
                Text("Next run after \(next), "
                     + "at a completed scan while plugged in and the app is in the background.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        } header: {
            Text("Optional automatic maintenance")
        } footer: {
            Text("Only the categories you choose, with inactivity and open-file checks each time. "
                 + "Personal files, worktrees, and tool-managed stores are excluded. "
                 + "Review each run in your cleanup plan's History.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .disabled(checking)
    }

    private func binding(for id: String, title: String) -> Binding<Bool> {
        Binding(get: { selected.contains(id) }, set: { wanted in
            if wanted && enabled {
                let alert = NSAlert()
                alert.messageText = "Include \(title) in automatic maintenance?"
                alert.informativeText = "Eligible files unchanged for \(idleDays) days will move to Trash weekly."
                alert.addButton(withTitle: "Include Category")
                alert.addButton(withTitle: "Cancel")
                guard alert.runModal() == .alertFirstButtonReturn else { return }
            }
            if wanted { selected.insert(id) } else { selected.remove(id) }
            UserDefaults.standard.set(selected.sorted(), forKey: MaintenancePreferences.categoriesKey)
            if selected.isEmpty { enabled = false }
            preview = nil
        })
    }

    private func prepareToEnable() {
        Task {
            guard await previewFiles() else { return }
            let names = AutomaticMaintenance.categories.filter { selected.contains($0.id) }.map(\.title)
            let alert = NSAlert()
            alert.messageText = "Enable weekly maintenance for these categories?"
            alert.informativeText = names.joined(separator: ", ") + ".\n\n" + (preview ?? "")
                + "\n\nOnly files unchanged for \(idleDays) days qualify. Nothing is permanently deleted. "
                + "The first run is in a week, when plugged in and Disk Forecast is in the background."
            alert.addButton(withTitle: "Enable Weekly Maintenance")
            alert.addButton(withTitle: "Cancel")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            UserDefaults.standard.set(Date(), forKey: MaintenancePreferences.lastRunKey)
            enabled = true
        }
    }

    @discardableResult
    private func previewFiles() async -> Bool {
        guard !checking else { return false }
        checking = true
        defer { checking = false }
        guard await maintenance.refresh() else { preview = maintenance.note; return false }
        let entries = AutomaticMaintenance.candidates(in: maintenance.scan.items, selected: selected)
        let days = idleDays
        let eligible = await Task.detached(priority: .utility) {
            let deadline = Date().addingTimeInterval(30)
            return entries.filter { Date() < deadline && AutomaticMaintenance.hasBeenIdle($0.path, days: days) }
        }.value
        let bytes = eligible.reduce(0) { $0 + $1.bytes }
        preview = "\(eligible.count) items, about \(Bytes.format(bytes)), meet the inactivity rule now. "
            + "Anything in use or holding work is checked again at the run."
        return true
    }
}
