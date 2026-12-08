import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

struct DiskUsageLedgerTests {
    private let gigabyte: Int64 = 1_000_000_000
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// A 994.66 GB container like the one in the issue: 30 GB free, the usual volumes, and 3 MB the
    /// volumes don't account for.
    private func container() -> APFSContainer {
        APFSContainer(reference: "disk3", capacityBytes: 994_660_000_000, freeBytes: 30 * gigabyte, volumes: [
            .init(device: "disk3s1", name: "Macintosh HD", roles: ["System"], usedBytes: 12 * gigabyte),
            .init(device: "disk3s2", name: "Preboot", roles: ["Preboot"], usedBytes: 9 * gigabyte),
            .init(device: "disk3s3", name: "Recovery", roles: ["Recovery"], usedBytes: 1 * gigabyte),
            .init(device: "disk3s5", name: "Data", roles: ["Data"], usedBytes: 900 * gigabyte),
            .init(device: "disk3s6", name: "VM", roles: ["VM"], usedBytes: 22 * gigabyte)
        ])
    }

    private func home(_ bytes: Int64, skipped: [String] = [], denied: Int = 0) -> UsageMeasurement {
        UsageMeasurement(
            id: "home", title: "Your home folder", path: "/Users/me", bytes: bytes, measuredAt: now - 600,
            fullDiskAccess: true, deniedCount: denied, deniedSamples: denied > 0 ? ["/Users/me/Library/Locked"] : [],
            skippedPaths: skipped
        )
    }

    private func total(_ usage: CLIDiskUsage) -> Int64 {
        usage.categories.reduce(0) { $0 + ($1.bytes ?? 0) }
    }

    @Test func reconcilesKnownVolumesWithoutDoubleCounting() throws {
        let apps = UsageMeasurement(
            id: "applications", title: "Applications", path: "/Applications", bytes: 40 * gigabyte,
            measuredAt: now - 600,
            fullDiskAccess: true
        )
        // Inside the home folder, so already counted there.
        let inner = UsageMeasurement(
            id: "inner", title: "Inner", path: "/Users/me/code", bytes: 100 * gigabyte, measuredAt: now,
            fullDiskAccess: true
        )
        let usage = DiskUsageLedger.reconcile(
            container: container(), readAt: now, measurements: [home(751 * gigabyte), apps, inner], fullDiskAccess: true
        )
        #expect(usage.usedBytes == 964_660_000_000)
        #expect(total(usage) == usage.usedBytes)
        #expect(usage.categories.map(\.id) == [
            "home", "applications", "volume-vm", "volume-system", "volume-preboot", "volume-recovery",
            "container-overhead", "unexplained"
        ])
        #expect(usage.unexplainedBytes == 109 * gigabyte)
        let overhead = try #require(usage.categories.first { $0.id == "container-overhead" })
        #expect(overhead.bytes == 20_660_000_000)
        #expect(usage.categories.allSatisfy { $0.kind != .overlap })
        #expect(usage.categories.first { $0.id == "home" }?.source == "scan")
        #expect(usage.categories.first { $0.id == "volume-vm" }?.source == "apfs")
    }

    @Test func listsExcludedCloudStorageWithoutGuessingItsSize() throws {
        let cloud = "/Users/me/Library/CloudStorage"
        let exclusion = UsageExclusion(
            id: "excluded-cloud-storage", title: "Cloud storage folders", paths: [cloud, "/Users/me/Missing"],
            reason: "Never scanned."
        )
        let usage = DiskUsageLedger.reconcile(
            container: container(), readAt: now, measurements: [home(751 * gigabyte, skipped: [cloud])],
            exclusions: [exclusion], fullDiskAccess: true
        )
        let excluded = try #require(usage.notCounted.first { $0.id == "excluded-cloud-storage" })
        #expect(excluded.kind == .excluded)
        #expect(excluded.bytes == nil)
        // Only what the scan actually skipped is listed.
        #expect(excluded.scope == [cloud])
        #expect(total(usage) == usage.usedBytes)
        #expect(usage.unexplainedBytes == 149 * gigabyte)
    }

    @Test func reportsDeniedRootsWithPermissionContext() throws {
        var measurement = home(700 * gigabyte, denied: 3)
        measurement.stalledPaths = ["/Users/me/Documents"]
        let usage = DiskUsageLedger.reconcile(
            container: container(), readAt: now, measurements: [measurement], fullDiskAccess: false
        )
        let denied = try #require(usage.notCounted.first { $0.kind == .denied })
        #expect(denied.deniedFolders == 4)
        #expect(denied.bytes == nil)
        #expect(denied.scope == ["/Users/me/Library/Locked", "/Users/me/Documents"])
        #expect(denied.permission?.contains("without Full Disk Access") == true)
        #expect(usage.categories.first { $0.id == "home" }?.deniedFolders == 3)
        #expect(usage.categories.first { $0.id == "unexplained" }?.permission != nil)
        #expect(usage.permissions.contains("administrator"))
    }

    @Test func neverAddsMountedRuntimeFileSystems() {
        let mounts = [
            MountedFileSystem(device: "/dev/disk3s1s1", path: "/", type: "apfs"),
            MountedFileSystem(device: "/dev/disk3s6", path: "/System/Volumes/VM", type: "apfs"),
            MountedFileSystem(device: "devfs", path: "/dev", type: "devfs"),
            // A VM's disk, backed by a file in the home folder that the scan already counted.
            MountedFileSystem(device: "/dev/disk9s1", path: "/Volumes/Docker", type: "apfs"),
            MountedFileSystem(device: "virtio-fs", path: "/opt/runtime", type: "virtiofs")
        ]
        let usage = DiskUsageLedger.reconcile(
            container: container(), readAt: now, measurements: [home(751 * gigabyte)], mounts: mounts,
            fullDiskAccess: true
        )
        let listed = usage.notCounted.filter { $0.kind == .mount }
        #expect(listed.map(\.scope) == [["/Volumes/Docker"], ["/opt/runtime"]])
        #expect(listed.allSatisfy { $0.bytes == nil })
        #expect(usage.unexplainedBytes == 149 * gigabyte)
        #expect(total(usage) == usage.usedBytes)
    }

    @Test func takesSharedStorageBackOffWhenMeasuredFoldersOverlap() throws {
        let apps = UsageMeasurement(
            id: "applications", title: "Applications", path: "/Applications", bytes: 200 * gigabyte, measuredAt: now,
            fullDiskAccess: true
        )
        let usage = DiskUsageLedger.reconcile(
            container: container(), readAt: now, measurements: [home(751 * gigabyte), apps], fullDiskAccess: true
        )
        let overlap = try #require(usage.categories.first { $0.kind == .overlap })
        #expect(overlap.bytes == -51 * gigabyte)
        #expect(usage.unexplainedBytes == 0)
        #expect(total(usage) == usage.usedBytes)
    }

    @Test func saysWhatOutsideHomeWasNotMeasuredAndWhenScansAreStale() throws {
        var old = home(751 * gigabyte)
        old.measuredAt = now - 2 * 86_400
        let usage = DiskUsageLedger.reconcile(
            container: container(), readAt: now, measurements: [old], notMeasured: ["/Library", "/opt/homebrew"],
            fullDiskAccess: true
        )
        let outside = try #require(usage.notCounted.first { $0.kind == .notMeasured })
        #expect(outside.scope == ["/Library", "/opt/homebrew"])
        #expect(outside.uncertainty.contains("--outside"))
        #expect(usage.uncertainty.contains { $0.contains("over 12 hours") })
        #expect(DiskUsageLedger.outsideID("/opt/homebrew") == "outside-opt-homebrew")
    }

    /// Clones and hard links count once, and a sparse file counts what it allocates, not its length.
    @Test func measuresClonesHardLinksAndSparseFilesByAllocation() async throws {
        let root = TestFolders.make("usage")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let original = root.appending(path: "original.bin")
        try Data(repeating: 7, count: 4_000_000).write(to: original)
        #expect(clonefile(original.path, root.appending(path: "clone.bin").path, 0) == 0)
        #expect(link(original.path, root.appending(path: "link.bin").path) == 0)
        let sparse = FileManager.default.createFile(atPath: root.appending(path: "sparse.img").path, contents: nil)
        #expect(sparse)
        let handle = try FileHandle(forWritingTo: root.appending(path: "sparse.img"))
        try handle.truncate(atOffset: 50_000_000_000)
        try handle.close()

        let result = await DiskScanner(options: .init(root: root)).scan()
        let measurement = UsageMeasurement(
            id: "fixture", title: "Fixture", result: result, measuredAt: now, fullDiskAccess: true
        )
        #expect(measurement.bytes >= 4_000_000)
        #expect(measurement.bytes < 5_000_000)
    }

    @Test func parsesTheStartupContainerFromDiskutil() throws {
        let info = try PropertyListSerialization.data(
            fromPropertyList: ["APFSContainerReference": "disk5", "MountPoint": "/"], format: .xml, options: 0
        )
        let list = try PropertyListSerialization.data(fromPropertyList: ["Containers": [
            ["ContainerReference": "disk4", "CapacityCeiling": 524_288_000, "CapacityFree": 518_909_952, "Volumes": []],
            [
                "ContainerReference": "disk5", "CapacityCeiling": 389_554_413_568, "CapacityFree": 141_790_535_680,
                "Volumes": [
                    ["DeviceIdentifier": "disk5s1", "Name": "Macintosh HD", "Roles": ["System"],
                     "CapacityInUse": 13_755_641_856],
                    ["DeviceIdentifier": "disk5s5", "Name": "Data", "Roles": ["Data"], "CapacityInUse": 222_618_746_880]
                ]
            ]
        ]], format: .xml, options: 0)
        let container = try #require(APFSContainer.parse(info: info, list: list))
        #expect(container.reference == "disk5")
        #expect(container.usedBytes == 389_554_413_568 - 141_790_535_680)
        #expect(container.dataVolume?.device == "disk5s5")
        #expect(container.contains(device: "/dev/disk5s1s1"))
        #expect(!container.contains(device: "/dev/disk50s1"))
        #expect(APFSContainer.parse(info: Data(), list: list) == nil)
    }

    @Test func parsesTheUsageCommand() throws {
        #expect(try CLIArguments.parse(["usage"]) == .send(CLIRequest(action: .usage), json: false))
        #expect(try CLIArguments.parse(["usage", "--outside", "--json"])
            == .send(CLIRequest(action: .usage, outside: true), json: true))
        #expect(throws: CLIUsageError.self) { try CLIArguments.parse(["usage", "/Library"]) }
        // Requests without the new field encode as before.
        let data = try CLIProtocol.encoder().encode(CLIRequest(action: .status))
        let encoded = try #require(String(bytes: data, encoding: .utf8))
        #expect(!encoded.contains("outside"))
    }
}
