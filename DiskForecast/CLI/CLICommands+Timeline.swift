import DiskForecastCore

// Recording cleanups on the timeline, kept out of CLICommands.swift so it stays within the lint limits.
extension CLICommands {
    /// Records a CLI cleanup step on the timeline when it moved or deleted anything, and returns the step.
    @discardableResult
    func recordCleanup(_ step: CLIReclaimStep, batch: String?, items: Int) -> CLIReclaimStep {
        if items > 0 {
            AppDelegate.timeline.update { $0.recordCleanup(step, source: "cli", batch: batch, items: items) }
        }
        return step
    }
}
