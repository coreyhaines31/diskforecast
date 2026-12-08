import DiskForecastCore
import Foundation

/// `diskforecast changes`: which folders grew or shrank between two scans.
func describe(_ changes: CLIChanges) -> String {
    let format = Date.FormatStyle().month(.abbreviated).day()
    var lines = ["What changed from \(changes.since.formatted(format)) to \(changes.until.formatted(format)):"]
    func add(_ folders: [CLIFolderChange], depth: Int) {
        for folder in folders {
            let name = depth == 0 ? "~/" + folder.path : (folder.path as NSString).lastPathComponent
            let note: String
            let amount: String
            if folder.listedForFirstMeasured {
                note = folder.firstMeasured ? " (first measured)" : " (first measured inside)"
                amount = Bytes.format(folder.firstMeasured ? folder.newBytes : folder.firstMeasuredBytes)
            } else {
                note = folder.oldBytes == 0 ? " (new)" : folder.newBytes == 0 ? " (gone)" : ""
                amount = signed(folder.delta)
            }
            let size = amount.padding(toLength: 9, withPad: " ", startingAt: 0)
            lines.append(String(repeating: "  ", count: depth + 1) + size + " " + name + note)
            add(folder.children, depth: depth + 1)
        }
    }
    let firstMeasured = changes.folders.filter(\.listedForFirstMeasured)
    add(changes.folders.filter { !$0.listedForFirstMeasured }, depth: 0)
    if abs(changes.outsideHomeBytes) >= 1_000_000_000 {
        let size = signed(changes.outsideHomeBytes).padding(toLength: 9, withPad: " ", startingAt: 0)
        lines.append("  \(size) Outside your home folder (System Data, other accounts, and apps)")
    }
    if lines.count == 1 { lines.append("  No folder changed by more than 500 MB.") }
    if !firstMeasured.isEmpty || lines.contains(where: { $0.contains("(first measured") }) {
        lines.append("")
        lines.append(
            "First measured: the earlier scan couldn't read these folders, for example while Full Disk Access "
                + "was off, so their size isn't counted as growth."
        )
        add(firstMeasured, depth: 0)
    }
    if let gap = changes.freeSpaceGap {
        lines.append("")
        lines.append(gap)
    }
    if let keepsChanging = changes.keepsChanging {
        lines.append("")
        lines.append(describe(keepsChanging))
    }
    return lines.joined(separator: "\n")
}

/// Free space is swinging, so the folders that grew and shrank most from one scan to the next.
func describe(_ keepsChanging: CLIKeepsChanging) -> String {
    let format = Date.FormatStyle().month(.abbreviated).day()
    let days = FolderChurns.days(from: keepsChanging.since, to: keepsChanging.until)
    var lines = ["What keeps changing from \(keepsChanging.since.formatted(format)) to "
        + "\(keepsChanging.until.formatted(format)) (free space is swinging):"]
    for folder in keepsChanging.folders.map(\.churn) {
        lines.append("  ~/\(folder.path): \(folder.summary(days: days))")
        for inner in folder.inside {
            lines.append("    \(inner.path.dropFirst(folder.path.count + 1)): \(inner.summary(days: days))")
        }
    }
    return lines.joined(separator: "\n")
}
