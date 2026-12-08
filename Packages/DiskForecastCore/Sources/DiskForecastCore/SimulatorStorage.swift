import Foundation

/// Simulator storage in three parts that never overlap: each device's own apps and data, the
/// runtimes (disk images macOS mounts read-only), and the caches CoreSimulator shares between
/// devices. A runtime is counted once, by its disk image: its mounted volume shows the same bytes
/// again, so nothing under a mount is ever measured.
public enum SimulatorStorage {
    /// Caches CoreSimulator keeps for every user, outside the home folder. CoreSimulator holds and
    /// rebuilds them, so they're measured and explained, never removed.
    public static let sharedCachesFolder = "/Library/Developer/CoreSimulator/Caches"
    /// A simulator nobody has opened in this long is offered for deletion.
    public static let unusedAfterDays = 30

    public struct Totals: Sendable, Equatable {
        public let devices: Int64
        public let runtimes: Int64
        public let sharedCaches: Int64

        public init(devices: [SimulatorDevice], runtimes: [SimulatorRuntime], sharedCaches: Int64?) {
            self.devices = devices.reduce(0) { $0 + $1.dataBytes }
            self.runtimes = runtimes.reduce(0) { $0 + $1.bytes }
            self.sharedCaches = sharedCaches ?? 0
        }

        public var total: Int64 { devices + runtimes + sharedCaches }
    }

    public static func isBooted(_ device: SimulatorDevice) -> Bool {
        device.state == "Booted"
    }

    /// What's known about when a simulator was last used, said honestly when nothing is.
    public static func lastUse(_ device: SimulatorDevice, now: Date) -> String {
        if isBooted(device) { return "running now" }
        guard let used = device.lastUsed else { return "no record of when it was last used" }
        return "last used \(Age.phrase(from: used, to: now))"
    }

    /// "iPhone 17 Pro · iOS 26.4 · 4.06 GB · Shutdown · last used 3 weeks ago"
    public static func describe(_ device: SimulatorDevice, now: Date) -> String {
        var parts = [device.name, runtimeTitle(device.runtime), Bytes.format(device.dataBytes)]
        if let state = device.state { parts.append(state) }
        if !device.isAvailable { parts.append("runtime not installed") }
        parts.append(lastUse(device, now: now))
        return parts.joined(separator: " · ")
    }

    /// "com.apple.CoreSimulator.SimRuntime.iOS-26-4" as "iOS 26.4".
    public static func runtimeTitle(_ identifier: String) -> String {
        let name = identifier.replacingOccurrences(of: "com.apple.CoreSimulator.SimRuntime.", with: "")
        guard let dash = name.firstIndex(of: "-") else { return name }
        let platform = String(name[..<dash])
        let version = name[name.index(after: dash)...].split(separator: "-")
            .prefix { $0.allSatisfy(\.isNumber) }.joined(separator: ".")
        let title = platform == "xrOS" ? "visionOS" : platform
        return version.isEmpty ? title : "\(title) \(version)"
    }

    /// Simulators worth offering to delete: not running, with their runtime installed (those
    /// without one have their own fix), and not used in `days` days or never recorded as used.
    public static func unused(
        _ devices: [SimulatorDevice], now: Date, days: Int = unusedAfterDays
    ) -> [SimulatorDevice] {
        let cutoff = now.addingTimeInterval(-Double(days) * 86_400)
        return devices.filter { device in
            !isBooted(device) && device.isAvailable && (device.lastUsed.map { $0 < cutoff } ?? true)
        }
    }

    /// simctl's arguments for deleting the chosen simulators, checked against a fresh list right
    /// before it runs: one that has booted since, or that the list doesn't have, stays. Nil when
    /// none is left to delete.
    public static func deleteArguments(for udids: [String], current: [SimulatorDevice]) -> [String]? {
        let deletable = Set(current.filter { !isBooted($0) }.map(\.udid))
        let chosen = udids.filter { deletable.contains($0) && UUID(uuidString: $0) != nil }
        return chosen.isEmpty ? nil : ["simctl", "delete"] + chosen
    }

    /// What deleting the simulators loses, shown before it runs.
    public static func confirmation(for devices: [SimulatorDevice], now: Date) -> String {
        let listed = devices.prefix(8).map { "• " + describe($0, now: now) }
        let more = devices.count > 8 ? ["• and \(devices.count - 8) more"] : []
        return "Deletes these simulators with simctl, along with the apps installed in them and everything "
            + "those apps saved, like test accounts, documents, and settings. That can't be undone. Xcode "
            + "can make a new simulator of the same kind, empty. Any that has started since this list was "
            + "made stays.\n\n" + (listed + more).joined(separator: "\n")
    }

    /// The cache folders that are safe to measure: never one inside a mounted runtime, whose
    /// contents are the runtime's disk image, already counted.
    public static func cacheFolders(_ folders: [String], runtimes: [SimulatorRuntime]) -> [String] {
        let mounts = runtimes.compactMap(\.mountPath)
        return folders.filter { folder in
            !mounts.contains { folder == $0 || folder.hasPrefix($0 + "/") || $0.hasPrefix(folder + "/") }
        }
    }

    /// The space a folder takes on disk, as the scanner counts it: sparse files by what's allocated,
    /// a clone family once. Nil when it isn't there.
    public static func allocatedBytes(of folder: String) async -> Int64? {
        guard FileManager.default.fileExists(atPath: folder) else { return nil }
        return await DiskScanner(options: .init(root: URL(filePath: folder))).scan().tree.totalSize
    }

    /// What a simulator's own folder says it is, from its device.plist.
    public struct DeviceFolder: Sendable, Equatable {
        public let name: String
        public let runtime: String
        public let isBooted: Bool

        /// "iOS 26.4" or "iOS 26.4 · running now"
        public var detail: String {
            runtimeTitle(runtime) + (isBooted ? " · running now" : "")
        }

        public static func read(_ folder: String) -> DeviceFolder? {
            guard let data = FileManager.default.contents(atPath: folder + "/device.plist"),
                  let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                  let name = plist["name"] as? String
            else { return nil }
            // CoreSimulator's states: 1 is shut down, 3 is booted.
            return DeviceFolder(
                name: name, runtime: plist["runtime"] as? String ?? "", isBooted: plist["state"] as? Int == 3
            )
        }
    }
}
