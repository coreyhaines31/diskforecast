import DiskForecastCore

/// What `diskforecast trash` moved to the Trash, or would.
func describe(_ report: CLITrashReport) -> String {
    var lines: [String] = []
    if report.confirmed {
        lines.append(report.paths.isEmpty
            ? "Nothing was moved to the Trash."
            : "Moved \(Bytes.format(report.bytes)) to the Trash. Empty the Trash to reclaim the space, "
                + "or put it all back with: diskforecast undo")
    } else {
        lines.append("Would move \(Bytes.format(report.bytes)) to the Trash:")
    }
    lines += report.paths.map { "  " + shortened($0) }
    lines += report.reclaim?.lines ?? []
    for picked in report.selections ?? [] {
        lines.append("Picked \(Bytes.format(picked.bytes)) of the \(Bytes.format(picked.withinBytes)) in "
            + shortened(picked.within))
    }
    if let blocked = report.blocked, !blocked.isEmpty {
        let total = Bytes.format(report.blockedBytes ?? 0)
        lines.append("In use, so \(report.inactiveOnly == true ? "left" : "it can't move") (\(total)):")
        lines += blocked.map { item in
            let users = item.usedBy.map { "\($0.name) (\($0.pid))" }.joined(separator: ", ")
            return "  \(shortened(item.path)) · \(Bytes.format(item.bytes)) · used by \(users)"
        }
        if report.inactiveOnly != true, let eligible = report.eligibleBytes {
            lines.append("\(Bytes.format(eligible)) can go without quitting anything: add --inactive-only.")
        }
    }
    if !report.failed.isEmpty {
        lines.append("Couldn't move \(report.failed.count):")
        lines += report.failed.map { "  \(shortened($0.path)): \($0.reason)" }
    }
    if let recovery = report.recovery {
        lines.append("If deleted from the Trash (the size above is what the cleanup list attributes):")
        lines += recovery.explanation.map { "  " + $0 }
    }
    if !report.confirmed { lines.append("Run it again with --yes to move them.") }
    if let batch = report.batch {
        lines.append("Batch: \(batch). Delete just this batch from the Trash with: diskforecast purge \(batch)")
    }
    return lines.joined(separator: "\n")
}
