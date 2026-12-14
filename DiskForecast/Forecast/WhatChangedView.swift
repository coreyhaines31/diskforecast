import AppKit
import DiskForecastCore
import SwiftUI

/// Two folder snapshots to compare: the earliest in the chart's range and the latest.
struct SnapshotComparison {
    let old: FolderSnapshot
    let new: FolderSnapshot

    init?(store: FolderSnapshotStore, since date: Date) {
        guard let new = store.latest(), let old = store.baseline(since: date) else { return nil }
        self.old = old
        self.new = new
    }

    var outsideHome: Int64 { FolderChanges.outsideHomeDelta(from: old, to: new) }

    var freeSpaceGap: FreeSpaceGap? { FreeSpaceGap(from: old, to: new) }

    func changes(under parent: String = "") -> [FolderChange] {
        FolderChanges.changes(from: old, to: new, under: parent)
    }

    /// What used the most space over the last week, when it's at least 1 GB: a folder in the home
    /// folder, or everything outside it.
    static func grewMostThisWeek(in store: FolderSnapshotStore) -> (name: String, bytes: Int64)? {
        guard let comparison = SnapshotComparison(store: store, since: Date().addingTimeInterval(-7 * 86_400))
        else { return nil }
        var candidates: [(name: String, bytes: Int64)] = comparison.changes().map { ("~/" + $0.path, $0.delta) }
        candidates.append(("Outside your home folder", comparison.outsideHome))
        return candidates.filter { $0.bytes >= 1_000_000_000 }.max { $0.bytes < $1.bytes }
    }
}

/// Which folders grew or shrank between two scans, biggest change first. Each folder opens to
/// show which of its folders did it.
struct WhatChangedView: View {
    let comparison: SnapshotComparison?
    let home: String
    let openSystemData: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let comparison {
                Text("What changed since \(comparison.old.day.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(.headline)
                let top = comparison.changes()
                let outside = comparison.outsideHome
                if top.isEmpty && abs(outside) < 1_000_000_000 {
                    Text("No folder changed by more than 500 MB.")
                        .foregroundStyle(.secondary)
                } else {
                    let firstMeasured = top.filter(\.listedForFirstMeasured)
                    List {
                        ForEach(top.filter { !$0.listedForFirstMeasured }) {
                            ChangeRow(change: $0, comparison: comparison, home: home)
                        }
                        if abs(outside) >= 1_000_000_000 {
                            outsideRow(outside)
                        }
                        if !firstMeasured.isEmpty {
                            Section {
                                ForEach(firstMeasured) { ChangeRow(change: $0, comparison: comparison, home: home) }
                            } header: {
                                Text("First measured")
                            } footer: {
                                Text(
                                    "The earlier scan couldn't read these folders, for example while Full Disk "
                                        + "Access was off, so their size isn't counted as growth."
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listStyle(.bordered)
                    .frame(minHeight: 150)
                }
                if let gap = comparison.freeSpaceGap {
                    Text(gap.explanation)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("What changed").font(.headline)
                Text(
                    "\(Brand.name) saves folder sizes after each scan and compares them over time. "
                        + "It needs scans from two different days, so check back tomorrow."
                )
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func outsideRow(_ delta: Int64) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "gearshape").foregroundStyle(.secondary).frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text("Outside your home folder")
                Text("System Data, other accounts, and apps").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            DeltaText(delta: delta)
            Button("System Data…", action: openSystemData).controlSize(.small)
        }
    }
}

private struct ChangeRow: View {
    let change: FolderChange
    let comparison: SnapshotComparison
    let home: String

    var body: some View {
        if change.hasChildren {
            DisclosureGroup {
                ForEach(comparison.changes(under: change.path)) {
                    ChangeRow(change: $0, comparison: comparison, home: home)
                }
            } label: {
                label
            }
        } else {
            label
        }
    }

    private var label: some View {
        HStack(spacing: 8) {
            Image(systemName: change.isGone ? "folder.badge.minus" : "folder")
                .foregroundStyle(.secondary)
                .frame(width: 18)
                .accessibilityHidden(true)
            Text(change.path.contains("/") ? change.name : "~/" + change.path)
                .lineLimit(1)
                .truncationMode(.middle)
                .help("~/" + change.path)
            if change.isNew {
                Text("New")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(.orange.opacity(0.18), in: Capsule())
                    .foregroundStyle(.orange)
            } else if change.listedForFirstMeasured {
                Text(change.isFirstMeasured ? "First measured" : "First measured inside")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(.secondary.opacity(0.18), in: Capsule())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if change.listedForFirstMeasured {
                Text(Bytes.format(change.firstMeasuredSize)).monospacedDigit().foregroundStyle(.secondary)
            } else {
                DeltaText(delta: change.delta)
            }
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([URL(filePath: home + "/" + change.path)])
            } label: {
                Image(systemName: "magnifyingglass")
                    .frame(width: 22, height: 22).contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Show \(change.name) in Finder")
            .help(change.isGone ? "This folder no longer exists at this location." : "Show in Finder")
            .disabled(change.isGone)
        }
    }
}

/// "+88 GB" in orange when space was used, "−2 GB" in green when it came back.
struct DeltaText: View {
    let delta: Int64
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Text((delta > 0 ? "+" : "−") + Bytes.format(abs(delta)))
            .monospacedDigit()
            .foregroundStyle(contrast == .increased ? Color.primary : (delta > 0 ? .orange : .green))
            .accessibilityLabel("\(delta > 0 ? "Increased" : "Decreased") by \(Bytes.format(abs(delta)))")
    }
}
