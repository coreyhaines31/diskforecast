import Foundation

/// A disk image an installed app or tool needs to run, like a virtual machine's disk, an Android
/// emulator's system image, or a simulator runtime, told apart from a downloaded installer by
/// where it is, not by its extension. These never join the installer cleanup: removing one
/// breaks its app the next time it starts, even if nothing has it open now.
public struct ManagedImage: Sendable, Equatable {
    /// The app or tool it belongs to.
    public let owner: String
    /// Why it stays, and how to remove it with its owner when that's possible.
    public let reason: String

    /// Folders that belong to one app or tool, as consecutive folder names anywhere in a path, so
    /// the same layout inside an app's container counts too. Matched on whole names.
    static let contexts: [(folders: [String], image: ManagedImage)] = [
        (["Application Support", "Claude", "vm_bundles"], ManagedImage(
            owner: "Claude",
            reason: "It's the disk of Claude's virtual machine, which Claude needs to run. It isn't an installer."
        )),
        (["system-images"], ManagedImage(
            owner: "the Android SDK",
            reason: "It's an Android emulator system image. Remove it with Android Studio's SDK Manager or "
                + "sdkmanager --uninstall."
        )),
        ([".android", "avd"], ManagedImage(
            owner: "the Android Emulator",
            reason: "It's part of an Android virtual device. Remove the device in Android Studio's Device Manager."
        )),
        (["Developer", "CoreSimulator"], ManagedImage(
            owner: "Xcode's simulators",
            reason: "It's part of Xcode's simulators. Remove simulator runtimes in Xcode › Settings › Components "
                + "or with xcrun simctl runtime delete."
        )),
        (["Containers", "com.docker.docker"], ManagedImage(
            owner: "Docker", reason: "It's part of Docker's virtual machine. Reclaim space with Docker's own cleanup."
        )),
        ([".lima"], ManagedImage(
            owner: "Lima", reason: "It's the disk of a Lima virtual machine. Remove it with limactl delete."
        )),
        ([".colima"], ManagedImage(
            owner: "Colima", reason: "It's the disk of a Colima virtual machine. Remove it with colima delete."
        )),
        ([".tart"], ManagedImage(
            owner: "Tart", reason: "It's the disk of a Tart virtual machine. Remove it with tart delete."
        )),
        ([".orbstack"], ManagedImage(
            owner: "OrbStack", reason: "It's part of OrbStack's virtual machine. Remove machines in OrbStack."
        )),
        ([".local", "share", "containers"], ManagedImage(
            owner: "Podman", reason: "It's the disk of a Podman machine. Remove it with podman machine rm."
        ))
    ]

    /// Folders that are a whole virtual machine. What's inside one goes with the machine, from the
    /// app that runs it, never on its own.
    static let machineExtensions: Set<String> = ["utm", "pvm", "vmwarevm", "vbox"]

    /// Why `path` is an app's or tool's own disk image rather than an installer, or nil when it's
    /// neither in a managed folder nor attached as a disk right now. `mounted` holds the backing
    /// files of attached disk images, with their links resolved.
    public static func check(_ path: String, mounted: Set<String>) -> ManagedImage? {
        let isImage = DiskScanner.diskImageExtensions.contains((path as NSString).pathExtension.lowercased())
        guard isImage else { return nil }
        if mounted.contains(path) || mounted.contains(Trasher.resolved(path)) {
            return ManagedImage(owner: "macOS", reason: "It's attached as a disk right now. Eject it first.")
        }
        let folders = path.split(separator: "/").dropLast().map(String.init)
        if let context = contexts.first(where: { contains(folders, $0.folders) }) { return context.image }
        let isMachine = { (folder: String) in
            machineExtensions.contains((folder as NSString).pathExtension.lowercased())
        }
        if let machine = folders.last(where: isMachine) {
            let name = (machine as NSString).deletingPathExtension
            return ManagedImage(
                owner: name,
                reason: "It's the disk of the virtual machine \(name). Remove the whole machine in the app "
                    + "that runs it."
            )
        }
        return nil
    }

    private static func contains(_ folders: [String], _ run: [String]) -> Bool {
        guard folders.count >= run.count else { return false }
        return (0...(folders.count - run.count)).contains { Array(folders[$0..<($0 + run.count)]) == run }
    }

    /// The backing files of the disk images attached right now, from `hdiutil info`. Empty when it
    /// can't tell.
    public static func mounted() -> Set<String> {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/hdiutil")
        process.arguments = ["info", "-plist"]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard let result = try? TimedProcess.run(process, output: output, timeout: 5), result.succeeded else {
            return []
        }
        return parseMounted(result.data)
    }

    static func parseMounted(_ data: Data) -> Set<String> {
        guard let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let images = info["images"] as? [[String: Any]]
        else { return [] }
        return Set(images.compactMap { $0["image-path"] as? String })
    }
}

extension Trasher {
    /// Entries that are an app's own disk image or one attached right now, checked again right
    /// before moving, since the list may be from an older scan. `hdiutil` only runs when an entry
    /// is a disk image.
    func managedImages(
        in entries: [CleanupEntry], mounted: () -> Set<String> = ManagedImage.mounted
    ) -> [(path: String, reason: String)] {
        let isImage = { (path: String) in
            DiskScanner.diskImageExtensions.contains((path as NSString).pathExtension.lowercased())
        }
        let images = entries.filter { ([$0.path] + $0.companions).contains(where: isImage) }
        guard !images.isEmpty else { return [] }
        let attached = mounted()
        return images.compactMap { entry in
            for path in [entry.path] + entry.companions {
                if let image = ManagedImage.check(path, mounted: attached) { return (entry.path, image.reason) }
            }
            return nil
        }
    }
}
