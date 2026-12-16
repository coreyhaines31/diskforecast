import DiskForecastCore
import Testing

struct SpaceRuleTests {
    @Test func triggersAtNinetyPercentUsedAndWaitsForRecoveryAcrossLaunches() {
        var rule = SpaceRule()
        #expect(rule.target(free: 120, capacity: 1000, percent: 10) == nil)
        #expect(rule.target(free: 101, capacity: 1000, percent: 10) == nil)
        #expect(rule.target(free: 100, capacity: 1000, percent: 10) == 110)
        var restarted = SpaceRule(firedPercent: rule.firedPercent)
        #expect(restarted.target(free: 0, capacity: 0, percent: 10) == nil)
        #expect(restarted.target(free: 90, capacity: 1000, percent: 10) == nil)
        #expect(restarted.target(free: 101, capacity: 1001, percent: 10) == nil)
        #expect(restarted.target(free: 99, capacity: 1001, percent: 10) == 111)
    }

    @Test func appliesANewThresholdToAnAlreadyLowDisk() {
        var rule = SpaceRule(firedPercent: 10)
        #expect(rule.target(free: 0, capacity: 500_000_000_000, percent: 12) == 65_000_000_000)
    }
}
