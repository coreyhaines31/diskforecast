import DiskForecastCore
import Foundation

/// `diskforecast usage`: used space from the APFS container down, then what wasn't counted.
func describe(_ usage: CLIDiskUsage) -> String {
    let time = Date.FormatStyle().month(.abbreviated).day().hour().minute()
    var lines = ["Used \(Bytes.format(usage.usedBytes)) of \(Bytes.format(usage.capacityBytes)), "
        + "\(Bytes.format(usage.freeBytes)) free (APFS container \(usage.container), read "
        + "\(usage.readAt.formatted(time))):"]
    for category in usage.categories {
        let size = category.bytes.map { $0 < 0 ? "-" + Bytes.format(-$0) : Bytes.format($0) } ?? "?"
        var details: [String] = []
        if category.kind == .measured {
            details.append(category.scope.map(shortened).joined(separator: ", "))
            details += [category.measuredAt.map { "measured \($0.formatted(time))" }].compactMap { $0 }
        }
        let detail = details.joined(separator: ", ")
        lines.append("  \(size.padding(toLength: 9, withPad: " ", startingAt: 0)) \(category.title)"
            + (detail.isEmpty ? "" : " (\(detail))"))
    }
    if !usage.notCounted.isEmpty {
        lines.append("")
        lines.append("Not measured, so part of what's unexplained (or stored elsewhere, for mounts):")
        for category in usage.notCounted {
            let count = category.deniedFolders.map { " (\($0) folders)" } ?? ""
            guard category.kind != .mount else {
                lines.append("  \(category.title), mounted from elsewhere")
                continue
            }
            let scope = category.scope.prefix(3).map(shortened).joined(separator: ", ")
            lines.append("  \(category.title)\(count): " + scope + (category.scope.count > 3 ? ", …" : ""))
        }
    }
    lines.append("")
    lines.append(usage.fullDiskAccess ? "Full Disk Access is on." : "Full Disk Access is off.")
    lines.append(usage.permissions)
    lines += usage.uncertainty
    return lines.joined(separator: "\n")
}
