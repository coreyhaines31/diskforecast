import DiskForecastCore
import Foundation

// `diskforecast usage`, kept out of the class body so it stays short.
extension CLICommands {
    /// Used space reconciled from the APFS container down, from the last scan and, with `outside`,
    /// the big places outside the home folder measured now. Only reads; never asks for administrator access.
    func usage(outside: Bool) async -> CLIResponse {
        let fullAccess = FullDiskAccess.isGranted
        let roots = DiskUsageLedger.outsideRoots.filter { FileManager.default.fileExists(atPath: $0.path) }
        let measuredOutside = outside ? await Self.measure(roots, fullAccess: fullAccess) : []
        let reading = Task.detached(priority: .userInitiated) { APFSContainer.startup() }
        guard let container = await reading.value else {
            return CLIResponse(error: "Couldn't read the startup disk's APFS container from diskutil.")
        }
        var measurements: [UsageMeasurement] = []
        if let result = scan.result, let scannedAt = scan.finishedAt {
            measurements.append(UsageMeasurement(
                id: "home", title: "Your home folder", result: result, measuredAt: scannedAt,
                fullDiskAccess: scan.scannedWithFullDiskAccess
            ))
            if let applications = scan.applicationsBytes {
                measurements.append(UsageMeasurement(
                    id: "applications", title: "Applications", path: "/Applications", bytes: applications,
                    measuredAt: scannedAt, fullDiskAccess: scan.scannedWithFullDiskAccess
                ))
            }
        }
        measurements += measuredOutside
        let home = scan.home
        let cloud = FullDiskAccess.alwaysSkipped(home: home)
        var exclusions = [UsageExclusion(
            id: "excluded-cloud-storage", title: "Cloud storage folders", paths: cloud,
            reason: "Cloud drives like Google Drive, Dropbox, OneDrive, and iCloud Drive folders kept here are "
                + "never scanned: each asks for its own permission and most of their files live online."
        )]
        if !scan.scannedWithFullDiskAccess {
            exclusions.append(UsageExclusion(
                id: "excluded-privacy", title: "Folders macOS guards",
                paths: FullDiskAccess.protectedFolders(home: home).subtracting(cloud),
                reason: "Left out without Full Disk Access, so measuring never sets off permission prompts."
            ))
        }
        let ledger = DiskUsageLedger.reconcile(
            container: container, readAt: Date(), measurements: measurements, exclusions: exclusions,
            notMeasured: outside ? [] : roots.map(\.path), mounts: MountedFileSystem.current(),
            fullDiskAccess: fullAccess
        )
        var response = CLIResponse()
        response.usage = ledger
        if scan.isScanning { response.notes.append("A new scan is running. Home folder sizes are from the last one.") }
        return response
    }

    /// Measures each place outside the home folder at once, reading only what this app may read.
    private nonisolated static func measure(
        _ roots: [(path: String, title: String)], fullAccess: Bool
    ) async -> [UsageMeasurement] {
        await withTaskGroup(of: (Int, UsageMeasurement).self) { group in
            for (index, root) in roots.enumerated() {
                group.addTask {
                    let result = await DiskScanner(options: .init(root: URL(filePath: root.path))).scan()
                    return (index, UsageMeasurement(
                        id: DiskUsageLedger.outsideID(root.path), title: root.title, result: result,
                        measuredAt: Date(), fullDiskAccess: fullAccess
                    ))
                }
            }
            var measured: [(Int, UsageMeasurement)] = []
            for await item in group { measured.append(item) }
            return measured.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }
}
