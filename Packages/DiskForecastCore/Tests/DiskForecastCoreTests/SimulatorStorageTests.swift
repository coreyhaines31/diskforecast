import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

struct SimulatorStorageTests {
    let now = Date(timeIntervalSince1970: 1_796_000_000)
    let old = "2026-01-02T03:04:05Z"

    /// Shaped like `xcrun simctl list -j devices`: two runtimes, one booted simulator, one whose
    /// runtime is gone, one used recently, one used long ago, one never recorded as used.
    private var devicesJSON: String {
        let recent = ISO8601DateFormatter().string(from: now.addingTimeInterval(-2 * 86_400))
        return """
        {"devices": {
          "com.apple.CoreSimulator.SimRuntime.iOS-26-4": [
            {"name": "iPhone 17 Pro", "udid": "F7F2404A-B118-4B42-95D3-D01538BE8040", "state": "Booted",
             "isAvailable": true, "dataPathSize": 4000000000, "lastUsedAt": "\(old)"},
            {"name": "iPhone 17", "udid": "0D4C5D1E-1111-4B42-95D3-D01538BE8040", "state": "Shutdown",
             "isAvailable": true, "dataPathSize": 2000000000, "lastUsedAt": "\(recent)"},
            {"name": "iPad Air", "udid": "2B9A7C3D-2222-4B42-95D3-D01538BE8040", "state": "Shutdown",
             "isAvailable": true, "dataPathSize": 18000000}
          ],
          "com.apple.CoreSimulator.SimRuntime.watchOS-26-2": [
            {"name": "Apple Watch Ultra 3", "udid": "9E8F7A6B-3333-4B42-95D3-D01538BE8040", "state": "Shutdown",
             "isAvailable": true, "dataPathSize": 3000000000, "lastUsedAt": "\(old)"}
          ],
          "com.apple.CoreSimulator.SimRuntime.iOS-17-0": [
            {"name": "iPhone 15", "udid": "5C4D3E2F-4444-4B42-95D3-D01538BE8040", "state": "Shutdown",
             "isAvailable": false, "dataPathSize": 500000000, "availabilityError": "runtime profile not found"}
          ]
        }}
        """
    }

    private var devices: [SimulatorDevice] { Simulators.parseDevices(Data(devicesJSON.utf8)) }

    private func device(_ name: String) throws -> SimulatorDevice {
        try #require(devices.first { $0.name == name })
    }

    @Test func listsEachSimulatorWithItsRuntimeSizeStateAndUse() throws {
        #expect(try SimulatorStorage.describe(device("iPhone 17 Pro"), now: now)
            == "iPhone 17 Pro · iOS 26.4 · 4.0 GB · Booted · running now")
        #expect(try SimulatorStorage.describe(device("Apple Watch Ultra 3"), now: now)
            .hasSuffix("watchOS 26.2 · 3.0 GB · Shutdown · last used 11 months ago"))
        // No lastUsedAt isn't the same as never used: it says so.
        #expect(try SimulatorStorage.describe(device("iPad Air"), now: now)
            .hasSuffix("Shutdown · no record of when it was last used"))
        #expect(try SimulatorStorage.describe(device("iPhone 15"), now: now).contains("runtime not installed"))
    }

    @Test func offersOnlyUnusedSimulatorsAndNeverARunningOne() {
        let unused = SimulatorStorage.unused(devices, now: now).map(\.name)
        // Booted (even if last used long ago), recently used, and runtime-less ones stay off it.
        #expect(unused == ["Apple Watch Ultra 3", "iPad Air"])
    }

    @Test func checksAgainRightBeforeDeleting() throws {
        let watch = try device("Apple Watch Ultra 3").udid
        let pad = try device("iPad Air").udid
        let both = SimulatorStorage.deleteArguments(for: [watch, pad], current: devices)
        #expect(both == ["simctl", "delete", watch, pad])
        // The watch booted since the list was made: it stays.
        var booted = devices
        let index = try #require(booted.firstIndex { $0.udid == watch })
        booted[index].state = "Booted"
        #expect(SimulatorStorage.deleteArguments(for: [watch, pad], current: booted) == ["simctl", "delete", pad])
        #expect(SimulatorStorage.deleteArguments(for: [watch], current: booted) == nil)
        // A simulator the fresh list doesn't have, or simctl failing to list any, deletes nothing.
        #expect(SimulatorStorage.deleteArguments(for: [pad], current: []) == nil)
        #expect(SimulatorStorage.deleteArguments(for: ["all"], current: devices) == nil)
    }

    @Test func explainsWhatDeletingLoses() throws {
        let text = SimulatorStorage.confirmation(for: [try device("iPad Air")], now: now)
        #expect(text.contains("apps installed in them") && text.contains("can't be undone"))
        #expect(text.contains("iPad Air · iOS 26.4"))
    }

    @Test func countsEachPartOnceAndNeverAMountedRuntime() throws {
        let data = Data("""
        {"A": {"identifier": "A", "platformIdentifier": "com.apple.platform.iphonesimulator", "version": "26.4",
               "sizeBytes": 8485747282, "deletable": true,
               "mountPath": "/Library/Developer/CoreSimulator/Volumes/iOS_23E244"},
         "B": {"identifier": "B", "platformIdentifier": "com.apple.platform.watchsimulator", "version": "26.2",
               "sizeBytes": 4000000000, "deletable": true,
               "mountPath": "/Library/Developer/CoreSimulator/Volumes/watchOS_23S1"}}
        """.utf8)
        let runtimes = Simulators.parseRuntimes(data)
        #expect(runtimes.map(\.mountPath) == [
            "/Library/Developer/CoreSimulator/Volumes/iOS_23E244",
            "/Library/Developer/CoreSimulator/Volumes/watchOS_23S1"
        ])
        // A folder inside, or holding, a mounted runtime would count its disk image twice.
        let folders = [
            SimulatorStorage.sharedCachesFolder,
            "/Library/Developer/CoreSimulator/Volumes/iOS_23E244/Library/Caches",
            "/Library/Developer/CoreSimulator/Volumes"
        ]
        #expect(SimulatorStorage.cacheFolders(folders, runtimes: runtimes) == [SimulatorStorage.sharedCachesFolder])
        let totals = SimulatorStorage.Totals(devices: devices, runtimes: runtimes, sharedCaches: 7_360_000_000)
        #expect(totals.devices == 9_518_000_000)
        #expect(totals.runtimes == 12_485_747_282)
        #expect(totals.total == 9_518_000_000 + 12_485_747_282 + 7_360_000_000)
        #expect(SimulatorStorage.Totals(devices: [], runtimes: runtimes, sharedCaches: nil).total == 12_485_747_282)
    }

    @Test func namesRuntimes() {
        #expect(SimulatorStorage.runtimeTitle("com.apple.CoreSimulator.SimRuntime.iOS-26-4") == "iOS 26.4")
        #expect(SimulatorStorage.runtimeTitle("com.apple.CoreSimulator.SimRuntime.xrOS-27-0") == "visionOS 27.0")
        #expect(SimulatorStorage.runtimeTitle("com.apple.CoreSimulator.SimRuntime.iOS-27-2-iPhone19-4")
            == "iOS 27.2")
        #expect(SimulatorStorage.runtimeTitle("custom") == "custom")
    }

    @Test func measuresSharedCachesBySpaceTakenNotFileLength() async throws {
        let folder = TestFolders.make("SimulatorCaches")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // A sparse file: 1 GB long, almost nothing written.
        let sparse = folder.appending(path: "dyld_sim_shared_cache.sparse").path
        let descriptor = open(sparse, O_CREAT | O_WRONLY, 0o644)
        #expect(descriptor >= 0)
        #expect(lseek(descriptor, 1_000_000_000, SEEK_SET) == 1_000_000_000)
        #expect(write(descriptor, "x", 1) == 1)
        close(descriptor)
        // A file and its APFS clone share their blocks, so they count once.
        let original = folder.appending(path: "cache.bin")
        var bytes = Data(count: 4_000_000)
        bytes.withUnsafeMutableBytes { arc4random_buf($0.baseAddress, 4_000_000) }
        try bytes.write(to: original)
        #expect(clonefile(original.path, folder.appending(path: "cache-clone.bin").path, 0) == 0)

        let measured = try #require(await SimulatorStorage.allocatedBytes(of: folder.path))
        #expect(measured >= 4_000_000 && measured < 6_000_000)
        #expect(await SimulatorStorage.allocatedBytes(of: folder.appending(path: "missing").path) == nil)
    }

    @Test func cleanupListsSimulatorsForSimctlApartFromCaches() async throws {
        let base = TestFolders.make("SimulatorHome")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        let home = URL(filePath: Trasher.resolved(base.path))
        let devicesFolder = home.appending(path: "Library/Developer/CoreSimulator/Devices")
        func makeDevice(_ udid: String, name: String, state: Int) throws {
            let folder = devicesFolder.appending(path: udid)
            let data = folder.appending(path: "data")
            try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
            let plist: [String: Any] = [
                "UDID": udid, "name": name, "runtime": "com.apple.CoreSimulator.SimRuntime.iOS-26-4", "state": state
            ]
            try PropertyListSerialization.data(fromPropertyList: plist, format: .binary, options: 0)
                .write(to: folder.appending(path: "device.plist"))
            try Data(count: 3_000_000).write(to: folder.appending(path: "data/app.db"))
        }
        try makeDevice("F7F2404A-B118-4B42-95D3-D01538BE8040", name: "iPhone 17 Pro", state: 3)
        try makeDevice("9E8F7A6B-3333-4B42-95D3-D01538BE8040", name: "iPad Air", state: 1)
        try Data(count: 3_000_000).write(to: devicesFolder.appending(path: "device_set.plist"))
        let caches = home.appending(path: "Library/Developer/CoreSimulator/Caches/dyld")
        try FileManager.default.createDirectory(at: caches, withIntermediateDirectories: true)
        try Data(count: 3_000_000).write(to: caches.appending(path: "cache"))

        let scan = await DiskScanner(options: .init(root: home)).scan()
        let items = CleanupCatalog(home: home.path, now: now).items(from: scan)
        let simulators = try #require(items.first { $0.id == "simulator-devices" })
        #expect(simulators.action == .useTool("simctl") && simulators.group == .worthALook)
        #expect(Set(simulators.entries.map(\.name)) == ["iPhone 17 Pro", "iPad Air"])
        #expect(simulators.entries.first { $0.name == "iPhone 17 Pro" }?.detail == "iOS 26.4 · running now")
        #expect(simulators.entries.first { $0.name == "iPad Air" }?.detail == "iOS 26.4")
        // The caches under home stay their own item, so they're never counted with a simulator.
        #expect(items.first { $0.id == "simulator-caches" }?.entries.map(\.path)
            == [home.path + "/Library/Developer/CoreSimulator/Caches"])

        let maintenance = CLIMaintenance(simulators)
        #expect(maintenance.kind == .toolCommand && maintenance.tool == "simctl")
        #expect(maintenance.inspect == ["xcrun", "simctl", "list", "devices"])
        // No single command an agent could run: the person picks which go.
        #expect(maintenance.operation == nil && maintenance.reclaim.estimate == .unknown)
    }
}
