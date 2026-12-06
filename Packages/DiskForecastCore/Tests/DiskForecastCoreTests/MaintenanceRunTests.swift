@testable import DiskForecastCore
import Foundation
import Testing

struct MaintenanceRunTests {
    @Test func keepsWhereFilesWentWithoutClaimingTheyFreedSpace() throws {
        var report = Trasher.Report()
        report.moved = ["/home/project/.next"]
        report.movedBytes = 2_000_000_000
        report.inTrash = ["/home/project/.next": "/home/.Trash/.next"]
        let run = MaintenanceRun(report: report, skipped: 2)
        let file = TestFolders.make("maintenance-history").appending(path: "runs.json")
        try MaintenanceRun.save([run], to: file)
        let restored = try #require(MaintenanceRun.load(from: file).first)
        #expect(restored.moves.first?.trash == "/home/.Trash/.next")
        #expect(restored.summary == "Moved 2.0 GB to Trash")
        #expect(restored.notes.count == 1)
    }
}
