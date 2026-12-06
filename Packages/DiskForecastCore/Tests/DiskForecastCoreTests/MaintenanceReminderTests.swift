@testable import DiskForecastCore
import Foundation
import Testing

struct MaintenanceReminderTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func plan(free: Int64 = 150_000_000_000, trash: Int64? = 18_000_000_000) -> CleanupPlan {
        CleanupPlan(freeBytes: free, capacityBytes: 500_000_000_000, targetBytes: 100_000_000_000,
                    outlook: .steady, trashBytes: trash, items: [])
    }

    func due(_ plan: CleanupPlan, _ state: MaintenanceReminder.State) -> MaintenanceReminder? {
        MaintenanceReminder.due(plan: plan, state: state, headroomEnabled: true,
                                trashThreshold: 10_000_000_000, weeklyEnabled: true, now: now)
    }

    @Test func trashIsAnOpportunityOnAHealthyDisk() {
        #expect(due(plan(), .init(now: now))?.kind == .trash)
        #expect(due(plan(trash: nil), .init(now: now)) == nil)
    }

    @Test func headroomComesFirstAndRecordingPreventsADailyPileup() throws {
        let low = plan(free: 80_000_000_000)
        var state = MaintenanceReminder.State(now: now)
        let reminder = try #require(due(low, state))
        #expect(reminder.kind == .headroom)
        state.record(reminder, at: now)
        #expect(due(low, state) == nil)
        let tomorrow = now.addingTimeInterval(86_400)
        #expect(MaintenanceReminder.due(plan: low, state: state, headroomEnabled: true,
                                        trashThreshold: nil, weeklyEnabled: false, now: tomorrow) == nil)
    }

    @Test func dismissalsAndSnoozesSurviveARestart() throws {
        var state = MaintenanceReminder.State(now: now)
        state.dismiss(key: try #require(due(plan(), state)).key, at: now)
        let restored = try JSONDecoder().decode(MaintenanceReminder.State.self, from: JSONEncoder().encode(state))
        #expect(due(plan(), restored) == nil)
        #expect(due(plan(trash: 25_000_000_000), restored) == nil)
        state.snoozedUntil = now.addingTimeInterval(86_400)
        #expect(due(plan(free: 80_000_000_000), state) == nil)
        state.snoozedUntil = now.addingTimeInterval(-1)
        #expect(due(plan(free: 80_000_000_000), state)?.kind == .headroom)
    }

    @Test func weeklySummaryRequiresAWeekAndSomethingUseful() {
        let oldState = MaintenanceReminder.State(now: now.addingTimeInterval(-8 * 86_400))
        #expect(MaintenanceReminder.due(plan: plan(), state: oldState, headroomEnabled: false,
                                        trashThreshold: nil, weeklyEnabled: true, now: now)?.kind == .weekly)
        #expect(due(plan(trash: 0), oldState) == nil)
        #expect(MaintenanceReminder.due(plan: plan(trash: 0), state: oldState, headroomEnabled: false,
                                        trashThreshold: nil, weeklyEnabled: true,
                                        growth: ("~/Downloads", 12_000_000_000), now: now)?.kind == .weekly)
    }

    @Test func snoozingUntilTheWeekendMeansSaturdayMorning() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let next = MaintenanceReminder.nextWeekend(after: now, calendar: calendar)
        #expect(next > now)
        #expect(calendar.component(.weekday, from: next) == 7)
        #expect(calendar.component(.hour, from: next) == 10)
    }
}
