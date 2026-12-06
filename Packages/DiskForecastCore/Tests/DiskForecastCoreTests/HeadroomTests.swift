@testable import DiskForecastCore
import Testing

struct HeadroomTests {
    func assess(_ free: Int64, _ outlook: Forecast.Outlook = .steady, target: Int64 = 100_000_000_000) -> Headroom {
        Headroom.assess(freeBytes: free, capacityBytes: 500_000_000_000, targetBytes: target, outlook: outlook)
    }

    @Test func warnsBeforeTheTargetRatherThanBeforeFull() {
        #expect(assess(130_000_000_000, .filling(daysUntilFull: 26, bytesPerDay: -5e9)) == .approaching(days: 6))
        #expect(assess(140_000_000_000, .filling(daysUntilFull: 28, bytesPerDay: -5e9)) == .comfortable)
    }

    @Test func belowTargetWorksWithoutHistory() {
        #expect(assess(80_000_000_000, .learning(daysToGo: 2)) == .below(bytes: 20_000_000_000))
        #expect(assess(80_000_000_000, .gaining(bytesPerDay: 5e9)) == .below(bytes: 20_000_000_000))
    }

    @Test func doesNotInventATrendOrAcceptAnImpossibleTarget() {
        #expect(assess(130_000_000_000, .swinging(typicalBytes: 20_000_000_000)) == .comfortable)
        #expect(assess(130_000_000_000, target: 500_000_000_000) == .unavailable)
        #expect(assess(130_000_000_000, target: 0) == .unavailable)
        #expect(assess(130_000_000_000, .filling(daysUntilFull: 1, bytesPerDay: -.infinity)) == .comfortable)
    }
}
