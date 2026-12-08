import DiskForecastCore
import Foundation

// Planning toward a free-space target, kept out of CLICommands.swift so it stays within the lint limits.
extension CLICommands {
    /// `cleanup --target`: free space read now, what running programs use checked now, and a
    /// selection from the list the report came from. Nothing moves.
    func targetPlan(
        _ query: CLICleanupQuery, report: CLICleanupReport, inUse: (CleanupEntry) -> String?
    ) throws(CLIUsageError) -> CLITargetPlan {
        disk.refresh()
        return try CLITargetPlan(
            items: scan.items, query: query, home: scan.home, disk: (disk.freeBytes, disk.capacityBytes),
            report: report, trashBytes: scan.trashBytes, inUse: inUse, recovery: Self.sharedRecovery
        )
    }

    /// pnpm's node_modules hard-links its packages from the pnpm store, so trashing one frees little
    /// while the store keeps them. Other candidates are counted at their size on the list.
    private static func sharedRecovery(_ entry: CleanupEntry) -> CleanupRecovery? {
        guard entry.rebuildable == .nodeModules,
              FileManager.default.fileExists(atPath: entry.path + "/.pnpm") else { return nil }
        return CleanupRecovery(expectedBytes: 0, basis: .shared)
    }
}
