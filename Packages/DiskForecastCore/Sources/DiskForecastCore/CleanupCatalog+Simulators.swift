import Foundation

extension CleanupCatalog {
    /// Each simulator's own folder, named by what its device.plist says it is. Moving one to the
    /// Trash would leave CoreSimulator with a device it can't find, so simctl reclaims them, from
    /// the System Data window, which also shows when each was last used.
    func simulatorDevices(_ scan: ScanResult) -> [Candidate] {
        children(of: "Library/Developer/CoreSimulator/Devices", in: scan) { UUID(uuidString: $0) == nil }
            .map { candidate in
                let device = SimulatorStorage.DeviceFolder.read(candidate.path)
                return Candidate(path: candidate.path, detail: device?.detail, name: device?.name ?? "Simulator")
            }
    }
}
