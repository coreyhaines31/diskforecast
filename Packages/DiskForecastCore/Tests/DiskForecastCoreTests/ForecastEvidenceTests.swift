@testable import DiskForecastCore
import Foundation
import Testing

struct ForecastEvidenceTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }()
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let megabyte: Int64 = 1_000_000
    let gigabyte: Int64 = 1_000_000_000

    /// One reading a day ending today, starting at 400 GB free and moving by `changesMB` each day.
    /// `recoveredMB` credits a day's change (by index into `changesMB`) to a recorded cleanup.
    private func history(changesMB: [Int64], recoveredMB: [Int: Int64] = [:]) -> UsageHistory {
        var free = 400 * gigabyte
        let first = calendar.date(byAdding: .day, value: -changesMB.count, to: calendar.startOfDay(for: now))!
        var samples = [UsageSample(day: first, freeBytes: free, capacityBytes: 1_000 * gigabyte)]
        for (index, change) in changesMB.enumerated() {
            free += change * megabyte
            let day = calendar.date(byAdding: .day, value: index + 1, to: first)!
            samples.append(UsageSample(
                day: day, freeBytes: free, capacityBytes: 1_000 * gigabyte,
                recoveredBytes: (recoveredMB[index] ?? 0) * megabyte
            ))
        }
        return UsageHistory(samples: samples)
    }

    private func rate(_ history: UsageHistory) -> Double? {
        Forecast.bytesPerDay(history: history, now: now, calendar: calendar)
    }

    private func evidence(_ history: UsageHistory) throws -> Forecast.Evidence {
        try #require(Forecast.evidence(
            history: history, currentFreeBytes: history.samples.last!.freeBytes, now: now, calendar: calendar
        ))
    }

    // The December 7 histories, cut to the 14 readings the two-week window holds: the same earlier
    // changes, alternating heavy writing and quiet days. Before the cleanup the last day lost 12.5 GB;
    // after it the same day ended 32.4 GB higher, with 44.9 GB reclaimed.
    private let earlierMB: [Int64] = [
        -11_417, -322, -12_000, -300, -13_000, -200, -14_000, -100, -15_000, 0, -16_000, 100
    ]
    private let lastBeforeMB: Int64 = -12_500
    private var lastAfterMB: Int64 { lastBeforeMB + 44_900 }

    @Test func reproducesTheSavedHistoryAndKeepsThePaceWhenTheCleanupIsRecorded() throws {
        let before = history(changesMB: earlierMB + [lastBeforeMB])
        let unrecorded = history(changesMB: earlierMB + [lastAfterMB])
        let recorded = history(changesMB: earlierMB + [lastAfterMB], recoveredMB: [12: 44_900])
        // Only today's endpoint moved the typical day from 11.4 GB used to 0.32 GB.
        #expect(try #require(rate(before)) == -11_417_000_000)
        #expect(try #require(rate(unrecorded)) == -322_000_000)
        // With the cleanup recorded, the disk is still using what it used before.
        #expect(try #require(rate(recorded)) == -11_417_000_000)
        let evidence = try evidence(recorded)
        #expect(evidence.recoveredBytes == 44_900 * megabyte)
        #expect(evidence.cleanupDays == 1)
        #expect(evidence.unadjustedBytesPerDay == -322_000_000)
        #expect(evidence.unexplainedRises == 0)
        #expect(evidence.notes.contains { $0.contains("45 GB") && $0.contains("one-time") })
    }

    @Test func aRecordedCleanupDoesNotResetAFillingSoonAlert() throws {
        // 50 GB free after the cleanup: at 11.4 GB a day that's about four days.
        var samples = history(changesMB: earlierMB + [lastAfterMB], recoveredMB: [12: 44_900]).samples
        let shift = samples.last!.freeBytes - 50 * gigabyte
        samples = samples.map {
            UsageSample(day: $0.day, freeBytes: $0.freeBytes - shift, capacityBytes: $0.capacityBytes,
                        recoveredBytes: $0.recoveredBytes)
        }
        let recorded = UsageHistory(samples: samples)
        let outlook = Forecast.outlook(history: recorded, currentFreeBytes: 50 * gigabyte, now: now, calendar: calendar)
        guard case .filling(let days, _) = outlook else {
            Issue.record("Expected filling, got \(outlook)")
            return
        }
        #expect(days < 5)
        #expect(DiskAlert.due(
            outlook: outlook, freeBytes: 50 * gigabyte, capacityBytes: 1_000 * gigabyte, lastSent: nil, now: now
        ) == .fillingSoon)
    }

    @Test func anUnrecordedJumpIsKeptButMarkedUncertainWithARange() throws {
        // No cleanup recorded: the rise stays in the pace, since it may be macOS releasing space or a
        // real change, but the forecast says it's uncertain and how fast the faster days went.
        let evidence = try evidence(history(changesMB: earlierMB + [lastAfterMB]))
        #expect(evidence.bytesPerDay == -322_000_000)
        #expect(evidence.recoveredBytes == 0)
        #expect(evidence.unexplainedRises == 1)
        #expect(evidence.confidence == .low)
        #expect(evidence.fastBytesPerDay == -13_000_000_000)
        #expect(evidence.largeDrawdowns == 6)
        #expect(evidence.largestDrawdownBytes == 16 * gigabyte)
        let soonest = try #require(evidence.soonestDaysUntilFull)
        let free = Double(history(changesMB: earlierMB + [lastAfterMB]).samples.last!.freeBytes)
        #expect(abs(soonest - free / 13_000_000_000) < 0.001)
        #expect(evidence.notes.first?.contains("uncertain") == true)
        #expect(evidence.notes.contains { $0.contains("no cleanup recorded") })
    }

    @Test func slowFillingAfterACleanupShowsSinceTheCleanupAndWinsOnceItLasts() throws {
        // Five heavy days, a recorded cleanup, then eight days using 300 MB.
        let changes: [Int64] = Array(repeating: -11_000, count: 5) + [30_000] + Array(repeating: -300, count: 8)
        let recorded = history(changesMB: changes, recoveredMB: [5: 41_000])
        let evidence = try evidence(recorded)
        #expect(try #require(evidence.sinceCleanupBytesPerDay) == -300_000_000)
        #expect(evidence.sinceCleanupDays == 8)
        // Eight slow days of fourteen: the slower pace is now the typical day.
        #expect(try #require(rate(recorded)) == -300_000_000)
        #expect(evidence.notes.contains { $0.hasPrefix("Since the last cleanup: using 300 MB a day over 8 days") })
    }

    @Test func aWorkloadThatStoppedWithoutACleanupFollowsTheNewPace() throws {
        // A VM that wrote 9 GB a day was removed with nothing recorded as a cleanup: no jump, the
        // days just got quieter, and nothing is subtracted.
        let changes: [Int64] = Array(repeating: -9_000, count: 5) + Array(repeating: -500, count: 9)
        let evidence = try evidence(history(changesMB: changes))
        #expect(evidence.bytesPerDay == -500_000_000)
        #expect(evidence.bytesPerDay == evidence.unadjustedBytesPerDay)
        #expect(evidence.recoveredBytes == 0)
        #expect(evidence.unexplainedRises == 0)
        #expect(evidence.sinceCleanupBytesPerDay == nil)
    }

    @Test func repeatedCleanupAndWriteCyclesKeepTheWritingPace() throws {
        // Ten GB written a day, with 45 GB cleaned up every fourth day (35 GB net up that day).
        let changes: [Int64] = (0..<14).map { $0 % 4 == 3 ? 35_000 : -10_000 }
        let cleanups = Dictionary(
            uniqueKeysWithValues: changes.indices.filter { $0 % 4 == 3 }.map { ($0, Int64(45_000)) }
        )
        let recorded = history(changesMB: changes, recoveredMB: cleanups)
        let evidence = try evidence(recorded)
        #expect(evidence.bytesPerDay == -10_000_000_000)
        #expect(evidence.cleanupDays == 3)
        #expect(evidence.recoveredBytes == 135 * gigabyte)
        #expect(evidence.unexplainedRises == 0)
        // Every day wrote the same, so the typical day is a fair guide even with the cleanups.
        #expect(evidence.confidence == .medium)
        #expect(evidence.soonestDaysUntilFull == nil)
    }

    @Test func steadyFillingNeedsNoExplaining() throws {
        let evidence = try evidence(history(changesMB: [-2_000, -2_200, -1_900, -2_100, -2_000]))
        #expect(evidence.confidence == .high)
        #expect(evidence.notes.isEmpty)
    }

    @Test func historyKeepsWhatCleanupsRecoveredAcrossLaterReadings() throws {
        var history = UsageHistory()
        history.record(freeBytes: 10 * gigabyte, capacityBytes: 100 * gigabyte, at: now, calendar: calendar)
        history.recordRecovered(
            30 * gigabyte, freeBytes: 40 * gigabyte, capacityBytes: 100 * gigabyte, at: now, calendar: calendar
        )
        history.recordRecovered(
            5 * gigabyte, freeBytes: 45 * gigabyte, capacityBytes: 100 * gigabyte, at: now, calendar: calendar
        )
        history.record(freeBytes: 44 * gigabyte, capacityBytes: 100 * gigabyte, at: now, calendar: calendar)
        #expect(history.samples.count == 1)
        #expect(history.samples[0].recoveredBytes == 35 * gigabyte)
        #expect(history.samples[0].freeBytes == 44 * gigabyte)
        #expect(history.samples[0].lowestFreeBytes == 10 * gigabyte)
    }

    @Test func onlyWhatAStepMeasurablyRemovedCountsAsRecovered() {
        func step(_ phase: CLIReclaimStep.Phase, removed: Int64, change: Int64) -> CLIReclaimStep {
            CLIReclaimStep(
                phase: phase, estimatedBytes: removed, trashedBytes: phase == .trash ? 20 * gigabyte : 0,
                removedBytes: removed, freeBytesBefore: 50 * gigabyte, freeBytesAfter: 50 * gigabyte + change,
                measuredBefore: now, measuredAfter: now
            )
        }
        // Moving to the Trash frees nothing, even when free space grew meanwhile.
        #expect(step(.trash, removed: 0, change: 3 * gigabyte).recoveredBytes == 0)
        // Shared storage: 30 GB deleted, 12 GB came back.
        #expect(step(.delete, removed: 30 * gigabyte, change: 12 * gigabyte).recoveredBytes == 12 * gigabyte)
        // macOS released more at the same time: only what was purged is credited.
        #expect(step(.purge, removed: 10 * gigabyte, change: 25 * gigabyte).recoveredBytes == 10 * gigabyte)
        // Other programs wrote more than the purge gave back.
        #expect(step(.emptyTrash, removed: 5 * gigabyte, change: -2 * gigabyte).recoveredBytes == 0)
    }

    @Test func historySavedBeforeRecoveredSpaceWasKeptStillLoads() throws {
        let json = #"{"samples":[{"day":"2026-12-01T08:00:00Z","freeBytes":5,"capacityBytes":10}]}"#
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let history = try decoder.decode(UsageHistory.self, from: Data(json.utf8))
        #expect(history.samples[0].recoveredBytes == 0)
    }
}
