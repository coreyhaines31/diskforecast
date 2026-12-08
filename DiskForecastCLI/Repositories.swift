import DiskForecastCore
import Foundation

/// `cleanup --by-repository`: build and dependency folders by repository and checkout.
func describe(_ report: CLIRepositoryReport) -> String {
    var lines = ["Build and dependency folders: \(Bytes.format(report.bytes)) in \(report.checkouts) checkouts of "
        + "\(report.repositories) repositories. Extra worktrees and copies repeat "
        + "\(Bytes.format(report.repeatedBytes)); \(Bytes.format(report.reinstallableBytes)) comes back "
        + "with a reinstall or rebuild."]
    if !report.workspaces.isEmpty {
        lines.append("By the folder each checkout is in:")
        lines += report.workspaces.prefix(10).map { workspace in
            "  \(Bytes.format(workspace.bytes).padding(toLength: 8, withPad: " ", startingAt: 0)) "
                + "\(shortened(workspace.path)) · \(workspace.checkouts) checkouts"
        }
    }
    for group in report.groups {
        lines.append("")
        lines.append("\(group.name) · \(Bytes.format(group.bytes)) in \(group.checkoutCount) checkouts"
            + (group.repeatedBytes > 0 ? " · \(Bytes.format(group.repeatedBytes)) repeated" : ""))
        for checkout in group.checkouts ?? [] {
            var notes = [checkout.kind, activityPhrase(checkout)]
            if let work = checkout.localWork { notes.append(work + ", so the checkout stays") }
            if let tools = checkout.activeTools { notes.append("used by " + tools.joined(separator: ", ")) }
            lines.append("  \(Bytes.format(checkout.bytes).padding(toLength: 8, withPad: " ", startingAt: 0)) "
                + "\(shortened(checkout.path)) · \(notes.joined(separator: " · "))")
            for folder in checkout.folders.prefix(5) {
                let id = folder.candidate.map { " · \($0)" } ?? " · not on the cleanup list"
                lines.append("      \(Bytes.format(folder.bytes)) \((folder.path as NSString).lastPathComponent)"
                    + (folder.held.map { " (\($0))" } ?? "") + id)
            }
        }
    }
    if report.omitted > 0 {
        lines.append(report.nextCursor.map { "\(report.omitted) more repositories. Next page: --cursor \($0)" }
            ?? "\(report.omitted) more repositories.")
    }
    return lines.joined(separator: "\n")
}

private func activityPhrase(_ checkout: CLIRepositoryCheckout) -> String {
    let sure = checkout.activityConfidence == "high" ? "" : " (from file dates)"
    switch checkout.activity {
    case "inUse": return "in use now"
    case "active": return "worked in this week"
    case "recentButUnused": return "changed this month but not worked in" + sure
    default: return "idle" + sure
    }
}
