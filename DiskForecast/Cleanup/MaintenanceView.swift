import AppKit
import DiskForecastCore
import SwiftUI

struct MaintenanceView: View {
    let maintenance: MaintenanceController
    let openCleanup: () -> Void
    let openSystemData: () -> Void
    let openSettings: () -> Void

    private var busy: Bool {
        maintenance.isRefreshing || maintenance.isRunning || maintenance.scan.activity != nil
            || maintenance.scan.isScanning
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Stay ahead of a full disk").font(.title2.bold())
                    Text("\(Bytes.format(maintenance.disk.freeBytes)) free · "
                         + maintenance.plan.headroom.phrase(targetBytes: maintenance.plan.targetBytes))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if busy { ProgressView().controlSize(.small) }
                Button("Refresh") { Task { await maintenance.refresh() } }.disabled(busy)
            }
            .padding()
            Divider()
            List {
                Section("Your cleanup plan") {
                    trashRow
                    ForEach(maintenance.plan.items) { item in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(item.title)
                                Spacer()
                                Text("About \(Bytes.format(item.bytes))").monospacedDigit()
                            }
                            Text(item.preview()).font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 3)
                    }
                    if !maintenance.plan.items.isEmpty {
                        Text("These files can be rebuilt. Moving them to Trash keeps them recoverable; "
                             + "the space comes back after you empty it.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button("Review Rebuildable Files…") { maintenance.reviewCleanup() }
                            .disabled(busy)
                    } else if !busy {
                        Text("No rebuildable files to suggest right now.").foregroundStyle(.secondary)
                    }
                    if maintenance.plan.remainingBytes > 0 {
                        Text("To cover your target and a week at your recent pace, review other cleanup items "
                             + "or System Data for about \(Bytes.format(maintenance.plan.remainingBytes)) more.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Button("Browse All Cleanup Items…", action: openCleanup).disabled(busy)
                }
                if !maintenance.plan.tools.isEmpty {
                    Section("Clean with the owning tool") {
                        ForEach(maintenance.plan.tools) { item in
                            Text(item.title + " · " + Bytes.format(item.bytes) + " stored")
                        }
                        Text("Stored size isn't a reclaim estimate. Each tool previews its command before you run it.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button("Review System Data…", action: openSystemData).disabled(busy)
                    }
                }
                if let note = maintenance.note {
                    Section { Text(note).foregroundStyle(.secondary) }
                }
                if let until = maintenance.reminderState.snoozedUntil, until > Date() {
                    Section {
                        Text("Maintenance reminders paused until "
                             + until.formatted(date: .abbreviated, time: .shortened) + ".")
                        Button("Resume Reminders") { maintenance.reminderState.snoozedUntil = nil }
                    }
                }
                history
            }
            Divider()
            HStack {
                Button("Maintenance Settings…", action: openSettings)
                Spacer()
                Button("Dismiss Suggestions") { maintenance.dismissPlan() }
                Button("Remind Me This Weekend") { maintenance.snooze() }
            }
            .padding()
        }
        .task { await maintenance.refresh() }
    }

    private var trashRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Trash", systemImage: "trash")
                Spacer()
                Text(maintenance.plan.trashBytes.map(Bytes.format) ?? "Not measured")
                    .monospacedDigit()
            }
            if maintenance.plan.trashBytes == nil {
                Text("Measuring Trash requires Full Disk Access. You can always review it in Finder.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Open Trash", action: TrashFlow.openTrash)
            } else if maintenance.plan.trashBytes != 0 {
                Text("Emptying Trash permanently removes those files. Review them first.")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button("Open Trash", action: TrashFlow.openTrash)
                    Button("Review and Empty Trash…") {
                        Task {
                            guard await maintenance.refresh() else { return }
                            TrashFlow.confirmAndEmptyTrash(scan: maintenance.scan, disk: maintenance.disk)
                        }
                    }
                    .disabled(busy)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var history: some View {
        Section("Scheduled maintenance history") {
            if maintenance.runs.isEmpty {
                Text("No scheduled cleanups yet. Choose categories and enable weekly maintenance in Settings to start.")
                    .foregroundStyle(.secondary)
            }
            ForEach(maintenance.runs) { run in
                DisclosureGroup {
                    ForEach(run.moves.indices, id: \.self) { index in
                        Text((run.moves[index].source as NSString).abbreviatingWithTildeInPath)
                            .font(.caption).textSelection(.enabled)
                    }
                    ForEach(run.notes, id: \.self) { Text($0).font(.caption).foregroundStyle(.secondary) }
                    if !run.moves.isEmpty {
                        Text("To restore a file that's still there, open Trash and choose Put Back in Finder.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button("Open Trash", action: TrashFlow.openTrash)
                    }
                } label: {
                    Text(run.summary + " · " + run.date.formatted(date: .abbreviated, time: .shortened))
                }
            }
        }
    }
}
