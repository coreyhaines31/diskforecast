import DiskForecastCore

/// What `diskforecast purge` deleted from the Trash, or would.
func describe(_ purge: CLIPurgeReport) -> String {
    var lines: [String] = []
    if purge.confirmed {
        lines.append(purge.deletedBytes > 0
            ? "Deleted \(Bytes.format(purge.deletedBytes)) from the Trash (batch \(purge.batch))."
            : "Nothing was deleted from the Trash.")
        if let reclaim = purge.reclaim {
            lines += reclaim.lines
        } else if let freed = purge.measuredFreedBytes {
            lines.append("Free space grew by \(Bytes.format(freed)).")
        }
        if let target = purge.target { lines.append(target.line) }
    } else {
        lines.append("Would delete \(Bytes.format(purge.estimatedBytes)) from the Trash for good (batch "
            + "\(purge.batch)):")
        for item in purge.items {
            let note = item.status == "ready" ? "" : " (\(item.status): \(item.reason ?? ""))"
            lines.append("  \(Bytes.format(item.bytes).padding(toLength: 8, withPad: " ", startingAt: 0)) "
                + shortened(item.path) + note)
        }
    }
    if !purge.failed.isEmpty {
        lines.append("Couldn't delete \(purge.failed.count):")
        lines += purge.failed.map { "  \(shortened($0.path)): \($0.reason)" }
    }
    if !purge.confirmed, purge.items.allSatisfy({ $0.status == "ready" || $0.status == "inUse" }) {
        lines.append("This can't be undone. Run it again with --yes to delete them.")
    }
    return lines.joined(separator: "\n")
}
