import Foundation

/// The APFS container the startup disk lives in, as `diskutil` reports it: its physical size, what's
/// free, and what each volume in it uses. APFS keeps these counts itself, so they're the physical
/// truth the rest of the usage ledger is reconciled against. Reading them needs no administrator access.
public struct APFSContainer: Sendable, Equatable {
    public struct Volume: Sendable, Equatable {
        /// Like disk3s5.
        public var device: String
        public var name: String
        /// Like Data, System, Preboot, Recovery, VM, or Update. Empty for a plain volume.
        public var roles: [String]
        /// What APFS says the volume uses, snapshots included.
        public var usedBytes: Int64

        public init(device: String, name: String, roles: [String], usedBytes: Int64) {
            self.device = device
            self.name = name
            self.roles = roles
            self.usedBytes = usedBytes
        }

        public var isData: Bool { roles.contains("Data") }
    }

    /// Like disk3.
    public var reference: String
    public var capacityBytes: Int64
    public var freeBytes: Int64
    public var volumes: [Volume]

    public init(reference: String, capacityBytes: Int64, freeBytes: Int64, volumes: [Volume]) {
        self.reference = reference
        self.capacityBytes = capacityBytes
        self.freeBytes = freeBytes
        self.volumes = volumes
    }

    public var usedBytes: Int64 { max(0, capacityBytes - freeBytes) }

    /// The volume that holds the home folder and apps. Nil on a disk without the usual split.
    public var dataVolume: Volume? { volumes.first(where: \.isData) }

    /// Whether a device like disk3s1s1 (a snapshot of disk3s1) is in this container.
    public func contains(device: String) -> Bool {
        let name = device.hasPrefix("/dev/") ? String(device.dropFirst(5)) : device
        return name == reference || name.hasPrefix(reference + "s")
    }

    /// The container named by `diskutil info -plist /` (its APFSContainerReference), with its
    /// volumes from `diskutil apfs list -plist`. Nil when either can't be parsed.
    public static func parse(info: Data, list: Data) -> APFSContainer? {
        guard let info = plist(info), let reference = info["APFSContainerReference"] as? String,
              let containers = plist(list)?["Containers"] as? [[String: Any]],
              let container = containers.first(where: { $0["ContainerReference"] as? String == reference }),
              let capacity = int64(container["CapacityCeiling"]), let free = int64(container["CapacityFree"])
        else { return nil }
        let volumes = (container["Volumes"] as? [[String: Any]] ?? []).compactMap { volume -> Volume? in
            guard let device = volume["DeviceIdentifier"] as? String, let used = int64(volume["CapacityInUse"])
            else { return nil }
            return Volume(
                device: device, name: volume["Name"] as? String ?? device,
                roles: volume["Roles"] as? [String] ?? [], usedBytes: used
            )
        }
        return APFSContainer(reference: reference, capacityBytes: capacity, freeBytes: free, volumes: volumes)
    }

    /// Asks `diskutil` about the container holding `/`. Blocks for a second or so; call it off the main thread.
    public static func startup() -> APFSContainer? {
        guard let info = diskutil(["info", "-plist", "/"]),
              let reference = plist(info)?["APFSContainerReference"] as? String,
              let list = diskutil(["apfs", "list", "-plist", reference])
        else { return nil }
        return parse(info: info, list: list)
    }

    private static func diskutil(_ arguments: [String]) -> Data? {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/sbin/diskutil")
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard let result = try? TimedProcess.run(process, output: output, timeout: 20), result.succeeded
        else { return nil }
        return result.data
    }

    private static func plist(_ data: Data) -> [String: Any]? {
        (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any]
    }

    private static func int64(_ value: Any?) -> Int64? {
        (value as? NSNumber)?.int64Value
    }
}

/// A file system mounted somewhere on this Mac, from `getmntinfo`.
public struct MountedFileSystem: Sendable, Equatable {
    /// Like /dev/disk7s1, or a name like map auto_home for one with no device.
    public var device: String
    public var path: String
    public var type: String

    public init(device: String, path: String, type: String) {
        self.device = device
        self.path = path
        self.type = type
    }

    /// Kinds that hold no files of their own.
    static let synthetic: Set<String> = ["devfs", "autofs", "nullfs", "fdesc"]

    /// Everything mounted now.
    public static func current() -> [MountedFileSystem] {
        var pointer: UnsafeMutablePointer<statfs>?
        let count = getmntinfo(&pointer, MNT_NOWAIT)
        guard count > 0, let pointer else { return [] }
        return (0..<Int(count)).map { index in
            var info = pointer[index]
            func text<T>(_ field: inout T) -> String {
                withUnsafePointer(to: &field) {
                    $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
                }
            }
            return MountedFileSystem(
                device: text(&info.f_mntfromname), path: text(&info.f_mntonname), type: text(&info.f_fstypename)
            )
        }
    }
}
