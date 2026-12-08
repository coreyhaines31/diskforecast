import DiskForecastCore
import Foundation

extension SystemDataModel {
    /// Simulator runtimes, each simulator, and CoreSimulator's shared caches, kept apart and counted
    /// once each. Every fix is simctl's own command, shown and confirmed first.
    func simulatorsRow() async -> SystemDataRow? {
        guard let developer = await Tools.developerDirectory() else { return nil }
        let environment = ["DEVELOPER_DIR": developer]
        let xcrun = "/usr/bin/xcrun"
        async let devicesOutput = Shell.run(xcrun, ["simctl", "list", "-j", "devices"], environment: environment)
        async let runtimesOutput = Shell.run(xcrun, ["simctl", "runtime", "list", "-j"], environment: environment)
        let devices = Simulators.parseDevices(Data(await devicesOutput.text.utf8))
        let runtimes = Simulators.parseRuntimes(Data(await runtimesOutput.text.utf8))
        guard !devices.isEmpty || !runtimes.isEmpty else { return nil }
        var sharedCaches: Int64?
        for folder in SimulatorStorage.cacheFolders([SimulatorStorage.sharedCachesFolder], runtimes: runtimes) {
            sharedCaches = await SimulatorStorage.allocatedBytes(of: folder)
        }

        let now = Date()
        let totals = SimulatorStorage.Totals(devices: devices, runtimes: runtimes, sharedCaches: sharedCaches)
        var row = SystemDataRow(
            id: "simulators", title: "Simulators",
            explanation: "iOS and other simulator runtimes, each simulator's apps and data, and caches CoreSimulator "
                + "shares between them. A runtime counts once, by its disk image, not again by its mounted volume. "
                + "Xcode downloads a runtime again from Settings › Components when you need it.",
            bytes: totals.total
        )
        row.details = runtimes.map { "\($0.title) runtime: \(Bytes.format($0.bytes))" }
            + ["\(devices.count) simulators: \(Bytes.format(totals.devices))"]
            + devices.map { "  " + SimulatorStorage.describe($0, now: now) }
        if let sharedCaches {
            row.details.append("Shared caches in \(SimulatorStorage.sharedCachesFolder): "
                + "\(Bytes.format(sharedCaches)). CoreSimulator manages and rebuilds these, so they aren't removed.")
        }
        row.fixes = simulatorFixes(devices: devices, runtimes: runtimes, now: now, environment: environment)
        return row
    }

    private func simulatorFixes(
        devices: [SimulatorDevice], runtimes: [SimulatorRuntime], now: Date, environment: [String: String]
    ) -> [SystemDataFix] {
        var fixes: [SystemDataFix] = []
        let unavailable = devices.filter { !$0.isAvailable }
        if !unavailable.isEmpty {
            fixes.append(SystemDataFix(
                title: "Delete \(unavailable.count) unavailable simulators",
                confirmation: "Deletes simulators whose runtime is no longer installed. They can't run anyway.",
                command: "xcrun simctl delete unavailable"
            ) {
                await Shell.run(
                    "/usr/bin/xcrun", ["simctl", "delete", "unavailable"], environment: environment,
                    timeout: Shell.fixTimeout
                )
            })
        }
        let unused = SimulatorStorage.unused(devices, now: now)
        if !unused.isEmpty {
            let bytes = unused.reduce(0) { $0 + $1.dataBytes }
            fixes.append(deleteSimulators(
                unused, title: "Delete \(unused.count) simulators unused for \(SimulatorStorage.unusedAfterDays)+ days "
                    + "(\(Bytes.format(bytes)))",
                now: now, environment: environment
            ))
            // The biggest on their own, for keeping the rest.
            for device in unused.prefix(3) where unused.count > 1 && device.dataBytes >= 100_000_000 {
                fixes.append(deleteSimulators(
                    [device], title: "Delete \(device.name), \(SimulatorStorage.runtimeTitle(device.runtime)) "
                        + "(\(Bytes.format(device.dataBytes)))",
                    now: now, environment: environment
                ))
            }
        }
        for runtime in runtimes where runtime.isDeletable {
            fixes.append(SystemDataFix(
                title: "Delete \(runtime.title) (\(Bytes.format(runtime.bytes)))",
                confirmation: "Deletes the \(runtime.title) simulator runtime. Simulators that use it stop working "
                    + "until you download it again in Xcode.",
                command: "xcrun simctl runtime delete \(runtime.identifier)"
            ) {
                await Shell.run(
                    "/usr/bin/xcrun", ["simctl", "runtime", "delete", runtime.identifier], environment: environment,
                    timeout: Shell.fixTimeout
                )
            })
        }
        return fixes
    }

    /// Deletes the chosen simulators with simctl, after listing them again so any that has started
    /// since stays.
    private func deleteSimulators(
        _ devices: [SimulatorDevice], title: String, now: Date, environment: [String: String]
    ) -> SystemDataFix {
        let udids = devices.map(\.udid)
        return SystemDataFix(
            title: title, confirmation: SimulatorStorage.confirmation(for: devices, now: now),
            command: "xcrun simctl delete " + udids.joined(separator: " ")
        ) {
            let xcrun = "/usr/bin/xcrun"
            let listed = await Shell.run(xcrun, ["simctl", "list", "-j", "devices"], environment: environment)
            let current = Simulators.parseDevices(Data(listed.text.utf8))
            guard let arguments = SimulatorStorage.deleteArguments(for: udids, current: current) else {
                return Shell.Output(status: 1, text: "None of those simulators can be deleted now: each is running "
                    + "or no longer listed.")
            }
            return await Shell.run(xcrun, arguments, environment: environment, timeout: Shell.fixTimeout)
        }
    }
}
