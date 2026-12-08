import DiskForecastCore
import Foundation

// Recovery estimates, kept out of CLICommands.swift so it stays within the lint limits.
extension CLICommands {
    /// What deleting `paths` together would give back, read from disk now, off the main thread.
    /// Reading stops after a minute and says it's incomplete.
    func recovery(for paths: [String]) async -> CLIRecoveryEstimate? {
        guard !paths.isEmpty else { return nil }
        let listed = scan.items.flatMap(\.entries).map(\.path)
        let carried = RecoveryEstimate.carriedAlong(selected: paths, listed: listed)
        return await Task.detached(priority: .userInitiated) {
            let snapshots = LocalSnapshots.current()
            let estimate = RecoveryWalk.estimate(
                paths, snapshots: snapshots ?? [], deadline: Date().addingTimeInterval(60)
            )
            return CLIRecoveryEstimate(estimate, snapshotsChecked: snapshots != nil, carriedAlong: carried)
        }.value
    }
}
