import DiskForecastCore

/// A plan to reach a free-space target: what's short, the exact selection with what each costs to
/// get back, what it left and why, the decisions only the user can make, and the commands to run.
func describe(_ plan: CLITargetPlan) -> String {
    var lines = plan.notes
    if !plan.selected.isEmpty {
        lines.append("")
        lines.append("Selected (\(plan.confidence) confidence, from list \(plan.snapshot)):")
        for candidate in plan.selected {
            let expected = candidate.expectedBytes == candidate.bytes ? ""
                : " (expected \(Bytes.format(candidate.expectedBytes)), \(candidate.recovery))"
            lines.append("  \(column(candidate.bytes)) \(shortened(candidate.path))\(expected) · \(candidate.id)")
            lines.append("           \(candidate.cost)")
        }
    }
    if !plan.excluded.isEmpty {
        lines.append("")
        lines.append("Left out:")
        lines += plan.excluded.map { "  \(column($0.bytes)) \(shortened($0.path)): \($0.reason)" }
        if plan.excludedOmitted > 0 { lines.append("  and \(plan.excludedOmitted) more") }
    }
    if plan.shortfallBytes > 0, !plan.decisions.isEmpty {
        lines.append("")
        lines.append("Your decisions, not chosen by the plan:")
        for option in plan.decisions {
            lines.append("  \(column(option.bytes)) \(option.title) (\(option.candidates)) · id: \(option.item)")
            lines.append("           \(option.cost) \(option.howTo)")
        }
    }
    if !plan.commands.isEmpty {
        lines.append("")
        lines.append("To carry it out, run in order (use the batch trash prints):")
        lines += plan.commands.map { "  " + $0 }
    }
    return lines.joined(separator: "\n")
}

private func column(_ bytes: Int64) -> String {
    Bytes.format(bytes).padding(toLength: 8, withPad: " ", startingAt: 0)
}

/// Fills in how far free space is from `--target` after a purge, and says so when an app too old to
/// plan for a target answered `cleanup --target` without a plan.
func checkTarget(_ response: inout CLIResponse, request: CLIRequest, target: CLIFreeSpaceTarget?) {
    guard response.error == nil else { return }
    if request.cleanupQuery?.target != nil, response.cleanupReport?.plan == nil {
        response.error = "This version of Disk Forecast can't plan for a target. Update it, then try again."
    }
    if let target, response.purge?.confirmed == true, let after = response.purge?.freeBytesAfter {
        response.purge?.target = CLITargetProgress(target: target, freeBytes: after)
    }
}
