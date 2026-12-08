import DiskForecastCore

/// A filtered or paged part of the cleanup list: what matched out of the whole, this page, and how
/// to get the rest.
func describe(_ report: CLICleanupReport) -> String {
    if let plan = report.plan { return describe(plan) }
    var lines = ["Matched \(Bytes.format(report.matched.bytes)) in \(report.matched.candidates) of "
        + "\(report.total.candidates) entries (\(Bytes.format(report.total.bytes)) on the whole list)."]
    for item in report.items {
        let tool = item.tool.map { " · reclaim with \($0)'s own command" } ?? ""
        lines.append("  \(item.title) · \(Bytes.format(item.bytes)) in \(item.candidates) · id: \(item.id)\(tool)")
    }
    if let candidates = report.candidates, !candidates.isEmpty {
        lines.append("")
        for candidate in candidates {
            let note = candidate.eligible ? "" : " (\(candidate.reason ?? "not movable now"))"
            lines.append("  \(Bytes.format(candidate.bytes).padding(toLength: 8, withPad: " ", startingAt: 0)) "
                + shortened(candidate.path) + " · \(candidate.id)\(note)")
        }
    }
    if let missing = report.missing {
        lines.append("Not on the list now: \(missing.joined(separator: ", "))")
    }
    if let repositories = report.repositories {
        lines.append("")
        lines.append(describe(repositories))
    }
    if report.omitted > 0, report.repositories == nil {
        lines.append(report.nextCursor.map { "\(report.omitted) more. Next page: --cursor \($0)" }
            ?? "\(report.omitted) more not listed. Leave out --summary to list them.")
    }
    if let next = report.nextAction {
        lines.append("\(next.reason) Run: \(next.command)")
    }
    return lines.joined(separator: "\n")
}
