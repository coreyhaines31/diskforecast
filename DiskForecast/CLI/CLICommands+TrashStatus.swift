import DiskForecastCore

// The Trash in `status`, kept out of CLICommands.swift so it stays within the lint limits.
extension CLICommands {
    /// Measures the Trash again when Finder or the trash command changed it since it was measured,
    /// and says why it couldn't be read, when it couldn't.
    func trashNotes() async -> [String] {
        _ = await scan.currentTrashBytes()
        guard FullDiskAccess.isGranted, let reason = scan.trash.failure else { return [] }
        return [reason]
    }

    /// `status` with the Trash's size only while it's current, so a stale size, zero included, never
    /// reads as current, and how it was measured.
    func addingTrash(to status: CLIStatus) -> CLIStatus {
        var status = status
        status.trashBytes = scan.trash.isCurrent ? scan.trashBytes : nil
        status.trashMeasurement = CLITrashMeasurement(scan.trash)
        return status
    }
}
