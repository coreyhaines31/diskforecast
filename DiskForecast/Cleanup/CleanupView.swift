import AppKit
import DiskForecastCore
import SwiftUI

struct CleanupView: View {
    let scan: ScanModel
    let disk: DiskStatus
    let openSystemData: () -> Void
    @State private var selection: Set<String> = []
    @State private var seenItems: Set<String> = []
    @State private var copiedPrompt = false
    @Environment(\.controlActiveState) private var activeState
    /// What deleting the selection would give back, worked out again whenever it changes.
    @State private var recovery: RecoveryEstimate?

    private var selectedEntries: [CleanupEntry] {
        scan.items.flatMap(\.entries).filter { selection.contains($0.path) }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollViewReader { proxy in
                List {
                    ForEach(CleanupGroup.allCases, id: \.self) { group in
                        let items = scan.items.filter { $0.group == group }
                        if !items.isEmpty {
                            Section {
                                ForEach(items) { item in
                                    CleanupItemRow(
                                        item: item, selection: $selection, focused: scan.focusedItem == item.id,
                                        openSystemData: openSystemData
                                    )
                                    .id(item.id)
                                }
                            } header: {
                                HStack {
                                    Text(group.title)
                                    Spacer()
                                    Text(Bytes.format(items.reduce(0) { $0 + $1.bytes }))
                                }
                                .font(.headline)
                            }
                        }
                    }
                }
                .overlay {
                    if scan.items.isEmpty && !scan.isScanning {
                        ContentUnavailableView(
                            "Nothing to reclaim", systemImage: "checkmark.circle",
                            description: Text("No caches, build folders, or large downloads worth clearing right now.")
                        )
                    }
                }
                .onChange(of: scan.focusedItem, initial: true) { reveal(scan.focusedItem, with: proxy) }
            }
            Divider()
            footer
        }
        .onAppear(perform: selectNewSafeItems)
        // Finder or another app may have changed the Trash while this window was in the background.
        .onChange(of: activeState, initial: true) { if activeState == .key { scan.measureTrashIfNeeded() } }
        .onChange(of: scan.items.map(\.id)) { selectNewSafeItems() }
        .task(id: selectedPaths) { await estimateRecovery() }
    }

    /// The selection's paths with their companions, which go to the Trash with them.
    private var selectedPaths: [String] {
        selectedEntries.flatMap { [$0.path] + $0.companions }.sorted()
    }

    /// Reads the selection again after it settles. Shared files count only when every link is in it.
    private func estimateRecovery() async {
        recovery = nil
        let paths = selectedPaths
        guard !paths.isEmpty, (try? await Task.sleep(for: .milliseconds(400))) != nil else { return }
        let task = Task.detached(priority: .utility) {
            RecoveryWalk.estimate(
                paths, snapshots: LocalSnapshots.current() ?? [], deadline: Date().addingTimeInterval(60),
                isCancelled: { Task.isCancelled }
            )
        }
        let estimate = await withTaskCancellationHandler { await task.value } onCancel: { task.cancel() }
        if !Task.isCancelled { recovery = estimate }
    }

    /// The estimate's parts, and what goes with the selection that's listed under another item.
    private func recoveryHelp(_ recovery: RecoveryEstimate) -> String {
        let listed = scan.items.flatMap(\.entries).map(\.path)
        let carried = RecoveryEstimate.carriedAlong(selected: selectedPaths, listed: listed)
        return (recovery.explanation + (carried.isEmpty ? [] : [CLIRecoveryEstimate.carriedNote(carried)]))
            .joined(separator: "\n")
    }

    /// Scrolls to the item the menu sent someone to, then lets the same item be sent to again.
    private func reveal(_ id: String?, with proxy: ScrollViewProxy) {
        guard let id else { return }
        // A window opening for the first time hasn't laid out its list yet.
        DispatchQueue.main.async {
            withAnimation { proxy.scrollTo(id, anchor: .top) }
            scan.focusedItem = nil
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Reclaim space").font(.title2.bold())
                Text(summary).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if case .scanning(let files) = scan.state {
                ProgressView().controlSize(.small)
                Text("Measuring… \(files.formatted(.number.notation(.compactName))) files")
                    .foregroundStyle(.secondary)
            } else if let activity = scan.activity {
                ProgressView().controlSize(.small)
                Text(activity).foregroundStyle(.secondary)
            } else {
                Button("Rescan") { scan.scan() }
            }
        }
        .padding()
    }

    private var summary: String {
        guard let result = scan.result else { return "Measuring your home folder…" }
        let seconds = Int(result.duration.rounded())
        var text = "\(result.fileCount.formatted()) files measured in \(seconds) s. Everything goes to the Trash "
            + "unless you choose to delete it."
        if !scan.pendingFolders.isEmpty {
            let names = scan.pendingFolders.map { ($0 as NSString).lastPathComponent }
            text += " Waiting to measure \(names.formatted()): allow access when macOS asks."
        } else if !result.stalledPaths.isEmpty {
            text += " \(result.stalledPaths.count) folders weren't measured while macOS waited for permission."
        } else if !scan.scannedWithFullDiskAccess {
            text += " Some folders were skipped without Full Disk Access."
        }
        return text
    }

    private var selectionSummary: String {
        selection.isEmpty ? "Nothing selected" : "\(Bytes.format(selectedEntries.reduce(0) { $0 + $1.bytes })) selected"
    }

    private var footer: some View {
        HStack {
            Text(selectionSummary).foregroundStyle(.secondary)
            if let recovery, !selection.isEmpty {
                Text("· about \(Bytes.format(recovery.recoverableBytes))\(recovery.isExact ? "" : "+") comes back")
                    .foregroundStyle(.secondary)
                    .help(recoveryHelp(recovery))
            }
            Spacer()
            Button(scan.trashBytes.map { "Empty Trash (\(Bytes.format($0)))…" } ?? "Empty Trash…") {
                TrashFlow.confirmAndEmptyTrash(scan: scan, disk: disk)
            }
            // Only a current zero means empty; a Trash changed since it was measured may hold something.
            .disabled(scan.activity != nil || scan.trash.isConfirmedEmpty)
            Button(copiedPrompt ? "Copied" : "Copy Agent Prompt", action: copyAgentPrompt)
                .disabled(selection.isEmpty)
                .help("Copies what's selected as instructions for a coding agent like Claude Code or Codex.")
            Button("Move to Trash…") {
                let entries = selectedEntries
                let chosen = scan.items.compactMap { item -> CleanupItem? in
                    let picked = item.entries.filter { selection.contains($0.path) }
                    guard !picked.isEmpty else { return nil }
                    return CleanupItem(
                        id: item.id, title: item.title, explanation: item.explanation,
                        group: item.group, action: item.action, entries: picked
                    )
                }
                TrashFlow.confirmAndTrash(entries, summary: chosen, scan: scan, disk: disk)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selection.isEmpty || scan.activity != nil)
        }
        .padding()
    }

    private func copyAgentPrompt() {
        let selected = scan.items.flatMap { item in
            item.entries.filter { selection.contains($0.path) }.map { (entry: $0, title: item.title) }
        }
        let prompt = AgentPrompt.make(selected, freeBytes: disk.freeBytes, capacityBytes: disk.capacityBytes)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(prompt, forType: .string)
        copiedPrompt = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            copiedPrompt = false
        }
    }

    /// Safe items start checked the first time they show up; Worth a look items never do.
    private func selectNewSafeItems() {
        for item in scan.items where !seenItems.contains(item.id) {
            seenItems.insert(item.id)
            if item.group == .safeToClear && item.action == .trash {
                selection.formUnion(item.entries.map(\.path))
            }
        }
        let present = Set(scan.items.flatMap(\.entries).map(\.path))
        selection.formIntersection(present)
    }
}

private struct CleanupItemRow: View {
    let item: CleanupItem
    @Binding var selection: Set<String>
    let focused: Bool
    let openSystemData: () -> Void
    @State private var expanded = false

    private var selectedCount: Int { item.entries.filter { selection.contains($0.path) }.count }

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            ForEach(item.entries) { entry in
                HStack {
                    if item.action == .trash {
                        Toggle("", isOn: binding(for: entry.path)).labelsHidden()
                    }
                    if ScreenCapture.items.contains(item.id) {
                        CaptureThumbnail(path: entry.path)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.name).lineLimit(1).truncationMode(.middle)
                        if let detail = entry.detail {
                            Text(detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text(Bytes.format(entry.bytes)).monospacedDigit().foregroundStyle(.secondary)
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([URL(filePath: entry.path)])
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                    .buttonStyle(.borderless)
                    .help("Show in Finder")
                }
            }
        } label: {
            HStack(alignment: .top) {
                switch item.action {
                case .trash:
                    Button(action: toggleAll) {
                        Image(systemName: checkboxSymbol)
                            .foregroundStyle(selectedCount > 0 ? Color.accentColor : .secondary)
                    }
                    .buttonStyle(.borderless)
                case .useTool, .useApp:
                    Image(systemName: "wrench.and.screwdriver").foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(.body.weight(.medium))
                    Text(item.explanation).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    switch item.action {
                    case .trash: EmptyView()
                    case .useTool:
                        Button("Reclaim in System Data…", action: openSystemData).controlSize(.small)
                    case .useApp(let name, let bundleID):
                        Button("Open \(name)") { Self.open(bundleID) }.controlSize(.small)
                    }
                }
                Spacer()
                Text(Bytes.format(item.bytes)).monospacedDigit().font(.body.weight(.medium))
            }
        }
        .padding(.vertical, 2)
        .onChange(of: focused, initial: true) { if focused { expanded = true } }
    }

    private static func open(_ bundleID: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    private var checkboxSymbol: String {
        switch selectedCount {
        case 0: "square"
        case item.entries.count: "checkmark.square.fill"
        default: "minus.square.fill"
        }
    }

    private func toggleAll() {
        let paths = item.entries.map(\.path)
        if selectedCount == item.entries.count {
            selection.subtract(paths)
        } else {
            selection.formUnion(paths)
        }
    }

    private func binding(for path: String) -> Binding<Bool> {
        Binding {
            selection.contains(path)
        } set: { isOn in
            if isOn { selection.insert(path) } else { selection.remove(path) }
        }
    }
}
