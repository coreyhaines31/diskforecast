import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

struct ManagedImageTests {
    let home: URL

    /// The managed images seen offered as installers: Claude's VM disk, an Android SDK system
    /// image, and a simulator cryptex. Placed the way each tool lays them out.
    static let managed = [
        "Library/Application Support/Claude/vm_bundles/claudevm.bundle/rootfs.img",
        "Library/Android/sdk/system-images/android-35/google_apis/arm64-v8a/system.img",
        "Library/Developer/CoreSimulator/Cryptex/Images/bundle/iOS_22A3354.dmg"
    ]
    static let installer = "Downloads/Firefox 133.0.dmg"

    init() throws {
        let base = TestFolders.make("ManagedImageHome")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        home = URL(filePath: Trasher.resolved(base.path))
        for path in Self.managed + [Self.installer] {
            let url = home.appending(path: path)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            var data = Data(count: 2_000_000)
            data.withUnsafeMutableBytes { arc4random_buf($0.baseAddress, 2_000_000) }
            try data.write(to: url)
        }
    }

    private func items(mounted: Set<String> = []) async -> [CleanupItem] {
        let scan = await DiskScanner(options: .init(root: home, diskImageThreshold: 1_000_000)).scan()
        return CleanupCatalog(home: home.path, mountedImages: { mounted }).items(from: scan)
    }

    @Test func listsOnlyTheDownloadedInstaller() async throws {
        let items = await items()
        let images = try #require(items.first { $0.id == "disk-images" })
        #expect(images.entries.map(\.path) == [home.path + "/" + Self.installer])
        // Not offered anywhere else either, like under Big downloads or App caches.
        let listed = items.flatMap(\.entries).flatMap { [$0.path] + $0.companions }
        for path in Self.managed {
            #expect(!listed.contains { home.path + "/" + path == $0 || (home.path + "/" + path).hasPrefix($0 + "/") })
        }
    }

    @Test func leavesOutAnInstallerAttachedAsADisk() async {
        let items = await items(mounted: [home.path + "/" + Self.installer])
        #expect(items.flatMap(\.entries).isEmpty)
    }

    @Test func namesEachOwner() {
        let owners = Self.managed.map { ManagedImage.check(home.path + "/" + $0, mounted: [])?.owner }
        #expect(owners == ["Claude", "the Android SDK", "Xcode's simulators"])
        #expect(ManagedImage.check(home.path + "/" + Self.installer, mounted: []) == nil)
        #expect(ManagedImage.check(home.path + "/VMs/Ubuntu.utm/Data/disk.img", mounted: [])?.owner == "Ubuntu")
        // The extension alone isn't enough: a folder that merely shares a name isn't a match.
        #expect(ManagedImage.check(home.path + "/Downloads/Claude/rootfs.img", mounted: []) == nil)
        #expect(ManagedImage.check(home.path + "/Downloads/system-images.dmg", mounted: []) == nil)
    }

    /// A list from before the check, or one built by hand, still can't move them.
    @Test func trashChecksAgainWhenMoving() {
        let entries = (Self.managed + [Self.installer]).map {
            CleanupEntry(path: home.path + "/" + $0, bytes: 2_000_000)
        }
        let trasher = TestFolders.trasher(home: home.path, agentScratch: "/nonexistent", userTemp: "/nonexistent")
        let report = trasher.trash(entries)
        #expect(report.moved == [home.path + "/" + Self.installer])
        #expect(Set(report.failed.map(\.path)) == Set(Self.managed.map { home.path + "/" + $0 }))
        #expect(report.failed.first { $0.path.hasSuffix("system.img") }?.reason.contains("sdkmanager") == true)
        for path in Self.managed {
            #expect(FileManager.default.fileExists(atPath: home.path + "/" + path))
        }
    }

    @Test func trashLeavesAnAttachedImage() {
        let path = home.path + "/" + Self.installer
        let trasher = TestFolders.trasher(home: home.path, agentScratch: "/nonexistent", userTemp: "/nonexistent")
        let held = trasher.managedImages(in: [CleanupEntry(path: path, bytes: 1)], mounted: { [path] })
        #expect(held.map(\.path) == [path])
        #expect(trasher.managedImages(in: [CleanupEntry(path: home.path + "/Downloads", bytes: 1)]) { [path] }.isEmpty)
    }

    @Test func readsAttachedImagesFromHdiutil() throws {
        let info: [String: Any] = [
            "framework": "671",
            "images": [
                ["image-path": "/Users/me/Downloads/Firefox 133.0.dmg", "system-entities": []],
                ["image-type": "read-only"]
            ]
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        #expect(ManagedImage.parseMounted(data) == ["/Users/me/Downloads/Firefox 133.0.dmg"])
        #expect(ManagedImage.parseMounted(Data("nope".utf8)).isEmpty)
    }
}
