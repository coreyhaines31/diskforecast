@testable import DiskForecastCore
import Foundation
import Testing

struct ReclaimStepTests {
    private let gigabyte: Int64 = 1_000_000_000
    private let start = Date(timeIntervalSince1970: 1_796_000_000)

    private func step(
        _ phase: CLIReclaimStep.Phase, trashed: Int64 = 0, removed: Int64 = 0, before: Int64, after: Int64,
        pending: Int64? = nil, settled: Bool = true
    ) -> CLIReclaimStep {
        CLIReclaimStep(
            phase: phase, estimatedBytes: trashed + removed + 2 * gigabyte, blockedBytes: 2 * gigabyte,
            trashedBytes: trashed, removedBytes: removed, freeBytesBefore: before, freeBytesAfter: after,
            measuredBefore: start, measuredAfter: start.addingTimeInterval(3), pendingTrashBytes: pending,
            settled: settled
        )
    }

    @Test func keepsADecreaseSignedAndExplainsIt() {
        // 5 GB moved to the Trash while something else wrote 1.5 GB.
        let moved = step(.trash, trashed: 5 * gigabyte, before: 40 * gigabyte, after: 38_500_000_000)
        #expect(moved.measuredChangeBytes == -1_500_000_000)
        #expect(moved.freeSpaceLine == "Free space: 40 GB before, 39 GB after (−1.5 GB).")
        #expect(moved.explanation.contains("frees nothing yet"))
        #expect(moved.explanation.contains("shrank by 1.5 GB"))
        // The older field stays as it was: never negative.
        #expect(FreedSpace(estimate: nil, before: moved.freeBytesBefore, after: moved.freeBytesAfter).gained == 0)
    }

    @Test func tellsAShortfallThatSettledFromOneStillComingBack() {
        let settled = step(.purge, removed: 30 * gigabyte, before: 80 * gigabyte, after: 94 * gigabyte)
        #expect(settled.measurement == .settled)
        #expect(settled.explanation.contains("shared with files that stayed or kept by a snapshot"))
        let settling = step(.purge, removed: 30 * gigabyte, before: 80 * gigabyte, after: 94 * gigabyte, settled: false)
        #expect(settling.measurement == .settling)
        #expect(settling.explanation.contains("still releasing"))
        let matched = step(.purge, removed: 30 * gigabyte, before: 80 * gigabyte, after: 109 * gigabyte)
        #expect(matched.explanation == "Free space grew by about what was removed.")
    }

    @Test func saysWhatIsStillWaitingInTheTrash() {
        let moved = step(
            .trash, trashed: 5 * gigabyte, before: 40 * gigabyte, after: 40 * gigabyte, pending: 12 * gigabyte
        )
        #expect(moved.lines.contains("The Trash holds 12 GB, still taking space until it's emptied."))
        #expect(moved.dialogLines.first == "Estimate: 7.0 GB · moved to the Trash: 5.0 GB · stayed: 2.0 GB.")
        let unread = step(.trash, trashed: 5 * gigabyte, before: 40 * gigabyte, after: 40 * gigabyte)
        #expect(!unread.lines.contains { $0.contains("Trash holds") || $0.contains("Trash is empty") })
    }

    @Test func encodesWithCamelCaseKeysBesideTheOlderFields() throws {
        var report = CLITrashReport(confirmed: true, paths: ["/a"], bytes: 5 * gigabyte, measuredFreedBytes: 0)
        report.freeBytesBefore = 40 * gigabyte
        report.freeBytesAfter = 39 * gigabyte
        report.reclaim = step(.trash, trashed: 5 * gigabyte, before: 40 * gigabyte, after: 39 * gigabyte)
        let json = try #require(String(bytes: try CLIProtocol.encoder().encode(report), encoding: .utf8))
        for key in ["\"bytes\":5000000000", "\"measuredFreedBytes\":0", "\"freeBytesBefore\":40000000000",
                    "\"freeBytesAfter\":39000000000", "\"measuredChangeBytes\":-1000000000", "\"phase\":\"trash\"",
                    "\"measuredBefore\":\"", "\"measurement\":\"settled\""] {
            #expect(json.contains(key), "missing \(key)")
        }
        let decoded = try CLIProtocol.decoder().decode(CLITrashReport.self, from: Data(json.utf8))
        #expect(decoded == report)
        // A report from an app older than these fields still decodes.
        let old = #"{"confirmed":true,"paths":[],"bytes":0,"failed":[]}"#
        #expect(try CLIProtocol.decoder().decode(CLITrashReport.self, from: Data(old.utf8)).reclaim == nil)
    }

    @Test func countsWhatARunMovedAndWhatStayed() {
        let entries = [("/a", 3 * gigabyte), ("/b", 2 * gigabyte)].map { path, bytes in
            CleanupEntry(path: path, bytes: bytes)
        }
        var report = Trasher.Report()
        report.moved = ["/a"]
        report.movedBytes = 3 * gigabyte
        let moved = CLIReclaimStep(
            run: report, of: entries, freeBefore: (40 * gigabyte, start), freeAfter: (40 * gigabyte, start),
            pendingTrashBytes: nil
        )
        #expect(moved.phase == .trash)
        #expect((moved.estimatedBytes, moved.blockedBytes, moved.trashedBytes, moved.removedBytes)
            == (5 * gigabyte, 2 * gigabyte, 3 * gigabyte, 0))
        report.deleted = true
        let deleted = CLIReclaimStep(
            run: report, of: entries, freeBefore: (40 * gigabyte, start), freeAfter: (43 * gigabyte, start),
            pendingTrashBytes: nil
        )
        #expect(deleted.phase == .delete)
        #expect((deleted.trashedBytes, deleted.removedBytes) == (0, 3 * gigabyte))
    }

    @Test func readsAgainWhileFreeSpaceIsStillComingBack() async {
        var readings: [Int64] = [82, 90, 100, 108].map { $0 * gigabyte }
        var pauses = 0
        let result = await FreeSpaceSettling.read(before: 80 * gigabyte, expected: 30 * gigabyte) {
            readings.removeFirst()
        } pause: {
            pauses += 1
        }
        // 108 is 28 of the 30 expected, within a tenth, so it stops there.
        #expect(result.after == 108 * gigabyte)
        #expect(result.settled)
        #expect(pauses == 3)
    }

    @Test func stopsWhenFreeSpaceStopsMovingAndGivesUpAfterTheLastTry() async {
        var flat: [Int64] = [90 * gigabyte, 90 * gigabyte + 10_000_000]
        let stopped = await FreeSpaceSettling.read(before: 80 * gigabyte, expected: 30 * gigabyte) {
            flat.removeFirst()
        } pause: {}
        #expect(stopped.settled)
        #expect(stopped.after == 90 * gigabyte + 10_000_000)

        var climbing = (0...3).map { 82 * gigabyte + Int64($0) * gigabyte }
        let gaveUp = await FreeSpaceSettling.read(before: 80 * gigabyte, expected: 30 * gigabyte, attempts: 3) {
            climbing.removeFirst()
        } pause: {}
        #expect(!gaveUp.settled)
        #expect(gaveUp.after == 85 * gigabyte)
    }

    @Test func readsOnceForAMoveToTheTrash() async {
        var reads = 0
        let result = await FreeSpaceSettling.read(before: 80 * gigabyte, expected: 0) {
            reads += 1
            return 79 * gigabyte
        } pause: {}
        #expect(reads == 1)
        #expect(result.after == 79 * gigabyte)
        #expect(result.settled)
    }
}
