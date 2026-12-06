@testable import DiskForecastCore
import Foundation
import Testing

struct AutomaticMaintenanceTests {
    @Test func runsWeeklyOnlyWithPermissionFreshDataAndPower() {
        let now = Date()
        func due(enabled: Bool = true, selected: Set<String> = ["logs"],
                 scanned: Date? = now, last: Date? = nil, active: Bool = false, battery: Bool = false) -> Bool {
            AutomaticMaintenance.isDue(enabled: enabled, selected: selected, scannedAt: scanned, lastRun: last,
                                       isInactiveAndPluggedIn: !active && !battery, now: now)
        }
        #expect(due())
        #expect(!due(enabled: false))
        #expect(!due(selected: []))
        #expect(!due(scanned: nil))
        #expect(!due(scanned: now.addingTimeInterval(-301)))
        #expect(!due(last: now.addingTimeInterval(-86_400)))
        #expect(due(last: now.addingTimeInterval(-7 * 86_400)))
        #expect(!due(active: true))
        #expect(!due(battery: true))
    }

    @Test func onlyExplicitlyChosenRebuildableCategoriesQualify() {
        func item(_ id: String, group: CleanupGroup = .safeToClear, action: CleanupAction = .trash,
                  companions: [String] = []) -> CleanupItem {
            CleanupItem(id: id, title: id, explanation: "", group: group, action: action,
                        entries: [CleanupEntry(path: "/home/\(id)", bytes: 1, companions: companions)])
        }
        let items = [item("logs"), item("idle-build-output"), item("downloads"), item("finished-worktrees"),
                     item("xcode-derived-data", group: .worthALook),
                     item("logs", companions: ["/home/other"])]
        #expect(AutomaticMaintenance.candidates(in: items, selected: ["logs", "downloads", "finished-worktrees"])
            .map(\.path) == ["/home/logs"])
        #expect(AutomaticMaintenance.candidates(in: items, selected: []).isEmpty)
    }

    @Test func aWriteDeepInsidePreventsUnattendedCleanup() throws {
        let root = TestFolders.make("maintenance")
        let nested = root.appending(path: "a/b")
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        let file = nested.appending(path: "output")
        try Data("build".utf8).write(to: file)
        #expect(!AutomaticMaintenance.hasBeenIdle(root.path, days: 7))
        // Moving the clock also tests metadata age; merely backdating mtime cannot fool this check.
        #expect(AutomaticMaintenance.hasBeenIdle(root.path, days: 7, now: Date().addingTimeInterval(8 * 86_400)))
        #expect(!AutomaticMaintenance.hasBeenIdle(root.path, days: 0))
    }

    @Test func unknownPathsAndRootLinksStay() throws {
        let missing = TestFolders.make("missing")
        #expect(!AutomaticMaintenance.hasBeenIdle(missing.path, days: 7))
        let link = TestFolders.make("link")
        try FileManager.default.createSymbolicLink(atPath: link.path, withDestinationPath: "/tmp")
        #expect(!AutomaticMaintenance.hasBeenIdle(link.path, days: 7,
                                                  now: Date().addingTimeInterval(8 * 86_400)))
    }

    @Test func trasherRechecksInactivityAtTheMove() throws {
        let home = TestFolders.make("maintenance-home")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let file = home.appending(path: "build.log")
        try Data("new output".utf8).write(to: file)
        let report = TestFolders.trasher(home: home.path).trash(
            [CleanupEntry(path: file.path, bytes: 10)], openFiles: OpenFiles(processes: []), idleDays: 7
        )
        #expect(report.moved.isEmpty)
        #expect(report.failed.count == 1)
        #expect(report.failed.first?.reason.contains("Changed within 7 days") == true)
        #expect(FileManager.default.fileExists(atPath: file.path))
    }

    @Test func evenADeepOldCheckoutStaysDuringUnattendedCleanup() throws {
        let folder = TestFolders.make("deep-checkout")
        try FileManager.default.createDirectory(at: folder.appending(path: "a/b/c/d/e/.git"),
                                                withIntermediateDirectories: true)
        #expect(!AutomaticMaintenance.hasBeenIdle(folder.path, days: 7,
                                                  now: Date().addingTimeInterval(8 * 86_400)))
    }
}
