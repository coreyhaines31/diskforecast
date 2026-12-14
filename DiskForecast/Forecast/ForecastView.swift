import DiskForecastCore
import SwiftUI

/// The Forecast window: free space over a chosen range, where it's heading, and the numbers
/// behind the forecast.
struct ForecastView: View {
    enum Range: Int, CaseIterable, Identifiable {
        case twoWeeks = 14, month = 30, months = 120

        var id: Int { rawValue }

        var title: String {
            switch self {
            case .twoWeeks: "2 Weeks"
            case .month: "30 Days"
            case .months: "4 Months"
            }
        }
    }

    let disk: DiskStatus
    let scan: ScanModel
    let snapshots: FolderSnapshotStore
    let openSystemData: () -> Void
    @State private var range = Range.month
    @State private var comparison: SnapshotComparison?
    @State private var keepsChanging: KeepsChanging?

    var body: some View {
        let series = ForecastSeries(disk: disk, days: range.rawValue)
        GeometryReader { geometry in
            ScrollView {
                content(series)
                    .padding(24)
                    .frame(minHeight: geometry.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(minWidth: 560, minHeight: 480)
        .task(id: "\(range.rawValue)-\(scan.finishedAt?.timeIntervalSince1970 ?? 0)-\(disk.forecastPhrase)") {
            let start = series.start
            comparison = SnapshotComparison(store: snapshots, since: start)
            keepsChanging = KeepsChanging(store: snapshots, outlook: disk.outlook)
        }
    }

    private func content(_ series: ForecastSeries) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Bytes.format(disk.freeBytes)) free")
                        .font(.largeTitle.weight(.semibold).monospacedDigit())
                    Text("of \(Bytes.format(disk.capacityBytes))")
                        .foregroundStyle(.secondary)
                    if let warning = disk.lowSpaceWarning {
                        Label(warning, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .padding(.top, 4)
                    }
                    Text(disk.forecastPhrase)
                        .padding(.top, disk.lowSpaceWarning == nil ? 4 : 0)
                    if let notes = disk.forecastEvidence?.notes, !notes.isEmpty {
                        Text(notes.joined(separator: " "))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                    }
                }
                Spacer()
                Picker("History range", selection: $range) {
                    ForEach(Range.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .help("Change the chart and folder comparison. The forecast always uses the last two weeks.")
            }
            chart(series)
            if let keepsChanging {
                KeepsChangingView(keepsChanging: keepsChanging)
            }
            WhatChangedView(comparison: comparison, home: scan.home, openSystemData: openSystemData)
                .frame(maxHeight: .infinity, alignment: .top)
            Text("The forecast uses the typical daily change over the last two weeks, excluding space reclaimed "
                 + "by \(Brand.name). Your history stays on this Mac.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .help(Self.footnote)
        }
    }

    @ViewBuilder private func chart(_ series: ForecastSeries) -> some View {
        if series.history.count < 2 {
            ContentUnavailableView(
                "The chart fills in day by day",
                systemImage: "chart.xyaxis.line",
                description: Text(
                    "Keep \(Brand.name) running. The chart needs two days of readings and the forecast "
                        + "needs \(Forecast.minimumDays)."
                )
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            FreeSpaceChart(series: series)
                .frame(maxWidth: .infinity, minHeight: 200, idealHeight: 240, maxHeight: 280)
                .help("The solid line shows daily free space. A dashed line projects when it may run out.")
            facts(series)
        }
    }

    private func facts(_ series: ForecastSeries) -> some View {
        let fullDate = series.fullDate?.formatted(.dateTime.month(.abbreviated).day().year())
        let noDate = series.bytesPerDay == nil ? "Learning…" : "Not filling up"
        return Grid(alignment: .leading, horizontalSpacing: 32, verticalSpacing: 6) {
            GridRow {
                fact("Typical day", value: dailyChange(series.bytesPerDay))
                fact("Lowest in range", value: series.lowest.map(Self.lowestText) ?? "—")
                fact("Estimated full date", value: fullDate ?? noDate)
            }
        }
    }

    private static let footnote = "Free space is saved every hour and checked every five minutes, or every minute "
        + "while space is low or falling fast. Each day keeps its last reading and its lowest. The forecast follows "
        + "the typical daily change over the last two weeks, so one big download or cleanup doesn't set it, and "
        + "leaves out space a cleanup here measurably got back, since that's one-time space. "
        + "Folder sizes are saved after each scan to show what changed. Your history stays on this Mac."

    private static func lowestText(_ point: ForecastSeries.Point) -> String {
        let bytes = Bytes.format(Int64(point.gigabytes * 1_000_000_000))
        return "\(bytes) on \(point.date.formatted(.dateTime.month(.abbreviated).day()))"
    }

    private func fact(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.body.monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func dailyChange(_ bytesPerDay: Double?) -> String {
        guard let bytesPerDay else { return "Needs \(Forecast.minimumDays) days" }
        if abs(bytesPerDay) < 100_000_000 { return "About the same" }
        let amount = Bytes.format(Int64(abs(bytesPerDay)))
        return bytesPerDay < 0 ? "\(amount) less free" : "\(amount) more free"
    }
}
