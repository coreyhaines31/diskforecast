import Foundation

public struct MaintenanceReminder: Sendable {
    public enum Kind: String, Sendable { case headroom, trash, weekly }

    public struct State: Codable, Sendable {
        public var startedAt: Date
        public var lastSent: Date?
        public var lastSummary: Date?
        public var snoozedUntil: Date?
        public var quietUntil: [String: Date] = [:]

        public init(now: Date = Date()) { startedAt = now }

        public mutating func record(_ reminder: MaintenanceReminder, at now: Date = Date()) {
            lastSent = now
            lastSummary = now
            quietUntil = quietUntil.filter { $0.value > now }
            quietUntil[reminder.key] = now.addingTimeInterval(7 * 86_400)
        }

        public mutating func dismiss(key: String, at now: Date = Date()) {
            quietUntil[key] = now.addingTimeInterval(30 * 86_400)
        }
    }

    public let kind: Kind
    public let key: String
    public let title: String
    public let body: String

    public static func due(
        plan: CleanupPlan, state: State, headroomEnabled: Bool, trashThreshold: Int64?, weeklyEnabled: Bool,
        growth: (name: String, bytes: Int64)? = nil, now: Date = Date()
    ) -> MaintenanceReminder? {
        guard state.snoozedUntil.map({ $0 > now }) != true,
              state.lastSent.map({ now.timeIntervalSince($0) < 86_400 }) != true else { return nil }
        let candidates: [MaintenanceReminder?] = [
            headroomEnabled ? headroom(plan) : nil,
            trashThreshold.flatMap { trash(plan, threshold: $0) },
            weeklyEnabled && now.timeIntervalSince(state.lastSummary ?? state.startedAt) >= 7 * 86_400
                ? weekly(plan, growth: growth) : nil
        ]
        return candidates.compactMap { $0 }.first { state.quietUntil[$0.key].map { $0 > now } != true }
    }

    public static func headroom(_ plan: CleanupPlan) -> MaintenanceReminder? {
        guard plan.headroom.needsAttention else { return nil }
        let phase: String
        if case .below = plan.headroom { phase = "below" } else { phase = "approaching" }
        return MaintenanceReminder(
            kind: .headroom, key: "headroom:\(plan.targetBytes):\(phase)",
            title: "Keep \(Bytes.format(plan.targetBytes)) free for your next project",
            body: plan.headroom.phrase(targetBytes: plan.targetBytes) + " " + plan.summary
        )
    }

    public static func trash(_ plan: CleanupPlan, threshold: Int64) -> MaintenanceReminder? {
        guard threshold > 0, let bytes = plan.trashBytes, bytes >= threshold else { return nil }
        return MaintenanceReminder(
            kind: .trash, key: "trash:\(bytes / max(threshold, 10_000_000_000))",
            title: "Your Trash holds \(Bytes.format(bytes))",
            body: "Review it and empty what you no longer need, before space gets tight."
        )
    }

    private static func weekly(_ plan: CleanupPlan, growth: (name: String, bytes: Int64)?) -> MaintenanceReminder? {
        let largeGrowth = growth.flatMap { $0.bytes >= 10_000_000_000 ? $0 : nil }
        guard plan.potentialBytes >= 10_000_000_000 || largeGrowth != nil else { return nil }
        let growthText = largeGrowth.map { "\($0.name) grew \(Bytes.format($0.bytes)) this week. " } ?? ""
        return MaintenanceReminder(
            kind: .weekly, key: "weekly:" + plan.opportunityKey + ":" + (largeGrowth?.name ?? ""),
            title: "Your weekly disk check-in", body: growthText + plan.summary
        )
    }

    public static func nextWeekend(after now: Date = Date(), calendar: Calendar = .current) -> Date {
        let saturday = DateComponents(hour: 10, weekday: 7)
        return calendar.nextDate(after: now, matching: saturday, matchingPolicy: .nextTime)
            ?? now.addingTimeInterval(7 * 86_400)
    }
}
