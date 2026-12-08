import Foundation

extension CLIMaintenance {
    /// Simulators are deleted with simctl, chosen one by one, so there's no single safe operation
    /// to hand an agent: the person picks them in System Data, which keeps any that's running.
    static func simulators(bytes: Int64) -> CLIMaintenance {
        CLIMaintenance(
            kind: .toolCommand, tool: "simctl",
            inspect: ["xcrun", "simctl", "list", "devices"],
            reclaim: .unknown(bytes, note: "Depends on which simulators are deleted. Pick them in Disk Forecast's "
                + "System Data window (diskforecast open system-data), which shows when each was last used. "
                + "Deleting one removes its installed apps and their data.")
        )
    }
}
