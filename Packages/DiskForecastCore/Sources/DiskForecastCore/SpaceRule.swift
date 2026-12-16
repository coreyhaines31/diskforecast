/// Remember the threshold that fired across launches. Only a reading above it rearms the rule.
public struct SpaceRule {
    public private(set) var firedPercent: Int

    public init(firedPercent: Int = 0) {
        self.firedPercent = firedPercent
    }

    /// Returns a cleanup target one percentage point above the trigger, even at exactly the limit.
    public mutating func target(free: Int64, capacity: Int64, percent: Int) -> Int64? {
        guard capacity > 0, free >= 0, (1...99).contains(percent) else { return nil }
        let limit = Int64(percent)
        if free > capacity / 100 * limit + capacity % 100 * limit / 100 {
            firedPercent = 0
            return nil
        }
        guard firedPercent != percent else { return nil }
        firedPercent = percent
        return capacity / 100 * (limit + 1) + (capacity % 100 * (limit + 1) + 99) / 100
    }
}
