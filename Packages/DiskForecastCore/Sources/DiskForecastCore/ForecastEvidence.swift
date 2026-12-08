import Foundation

/// What stands behind the forecast's typical day: how much of the recent change was one-time space
/// from cleanups, how far days vary, and how far free space fell on the worst of them. A cleanup can
/// move the typical day a long way without the disk filling any more slowly, so this keeps the
/// recovered space and the evidence of filling side by side.
extension Forecast {
    /// The change in free space from one reading to the next in the window.
    struct Interval: Equatable {
        /// The later reading's day.
        let day: Date
        /// How much free space grew, as read. Negative when it fell.
        let change: Int64
        /// What cleanups measurably got back on the later day.
        let recovered: Int64
        let days: Double

        /// What the disk itself did: the change without the space cleanups got back.
        var used: Int64 { change - recovered }
        var bytesPerDay: Double { Double(used) / days }
    }

    /// The changes between consecutive readings over the last two weeks. Nil with fewer than
    /// `minimumDays` readings.
    static func intervals(history: UsageHistory, now: Date, calendar: Calendar) -> [Interval]? {
        guard let start = calendar.date(byAdding: .day, value: -windowDays, to: calendar.startOfDay(for: now)) else {
            return nil
        }
        let recent = history.samples.filter { $0.day >= start }
        guard recent.count >= minimumDays else { return nil }
        let intervals = zip(recent, recent.dropFirst()).compactMap { earlier, later -> Interval? in
            let days = later.day.timeIntervalSince(earlier.day) / 86_400
            guard days > 0 else { return nil }
            return Interval(
                day: later.day, change: later.freeBytes - earlier.freeBytes, recovered: later.recoveredBytes, days: days
            )
        }
        return intervals.isEmpty ? nil : intervals
    }

    static func median(_ values: [Double]) -> Double? {
        let sorted = values.sorted()
        guard !sorted.isEmpty else { return nil }
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }

    /// A spread between the faster and slower days wider than this, and wider than twice the typical
    /// day, means the typical day is a poor guide on its own.
    static let wideSpreadBytesPerDay = 1_000_000_000.0

    public struct Evidence: Sendable, Equatable {
        /// The forecast's typical day, without the space cleanups got back.
        public let bytesPerDay: Double
        /// The typical day counting that space as if the disk had filled more slowly.
        public let unadjustedBytesPerDay: Double
        /// What cleanups measurably got back over the window, and on how many days.
        public let recoveredBytes: Int64
        public let cleanupDays: Int
        /// The middle half of days runs from `fastBytesPerDay` to `slowBytesPerDay`.
        public let fastBytesPerDay: Double
        public let slowBytesPerDay: Double
        /// How many changes between readings the window holds.
        public let days: Int
        /// Falls of `minimumSwingBytes` or more between readings, not counting recovered space, and the largest.
        public let largeDrawdowns: Int
        public let largestDrawdownBytes: Int64?
        /// Rises of `minimumJumpBytes` or more that no recorded cleanup explains: macOS releasing space,
        /// a cleanup made elsewhere, or a workload that went away. Never subtracted from the pace.
        public let unexplainedRises: Int
        /// The typical day since the last recorded cleanup, once there are two changes after it.
        public let sinceCleanupBytesPerDay: Double?
        public let sinceCleanupDays: Int
        /// When the disk would be full at the pace of the faster days, when that's filling.
        public let soonestDaysUntilFull: Double?
        public let confidence: ForecastConfidence

        /// Whether the typical day is worth qualifying: it leans on recorded cleanups or days vary widely.
        public var isWorthExplaining: Bool { confidence != .high || recoveredBytes > 0 }

        /// Plain sentences to show beside the forecast. Empty when the typical day speaks for itself.
        public var notes: [String] {
            guard isWorthExplaining else { return [] }
            var notes: [String] = []
            if confidence == .low {
                notes.append("This forecast is uncertain: a few big changes, not steady use, set most of the movement.")
            }
            if recoveredBytes > 0 {
                var line = "Cleanup got back \(Bytes.format(recoveredBytes)) in the last two weeks. That's one-time "
                    + "space, so the daily pace leaves it out"
                if abs(unadjustedBytesPerDay - bytesPerDay) >= Forecast.noiseBytesPerDay {
                    line += "; counting it would show \(Self.pace(unadjustedBytesPerDay))"
                }
                notes.append(line + ".")
            }
            if let since = sinceCleanupBytesPerDay {
                notes.append("Since the last cleanup: \(Self.pace(since)) over \(sinceCleanupDays) days.")
            }
            guard confidence != .high else { return notes }
            notes.append("On the middle half of days, free space went from \(Self.change(fastBytesPerDay)) "
                + "to \(Self.change(slowBytesPerDay)).")
            if largeDrawdowns > 0, let largest = largestDrawdownBytes {
                notes.append("It fell \(Bytes.format(Forecast.minimumSwingBytes)) or more on \(largeDrawdowns) "
                    + "of the last \(days) days, by up to \(Bytes.format(largest)).")
            }
            if unexplainedRises > 0 {
                notes.append("It also jumped \(Bytes.format(Forecast.minimumJumpBytes)) or more on "
                    + "\(unexplainedRises) day\(unexplainedRises == 1 ? "" : "s") with no cleanup recorded here, "
                    + "from macOS releasing space, a cleanup elsewhere, or a real change in use.")
            }
            if let soonest = soonestDaysUntilFull {
                let phrase = Forecast.phrase(days: soonest)
                let full = phrase.prefix(1).lowercased() + phrase.dropFirst()
                notes.append("At the pace of the faster days: \(full).")
            }
            return notes
        }

        /// "using 11 GB a day", "gaining 2.0 GB a day", "about the same each day".
        static func pace(_ bytesPerDay: Double) -> String {
            if bytesPerDay < -Forecast.noiseBytesPerDay { return "using \(Bytes.format(Int64(-bytesPerDay))) a day" }
            if bytesPerDay > Forecast.noiseBytesPerDay { return "gaining \(Bytes.format(Int64(bytesPerDay))) a day" }
            return "about the same each day"
        }

        /// "14 GB less a day", "300 MB more a day", "about the same".
        static func change(_ bytesPerDay: Double) -> String {
            if abs(bytesPerDay) < Forecast.noiseBytesPerDay { return "about the same" }
            return "\(Bytes.format(Int64(abs(bytesPerDay)))) \(bytesPerDay < 0 ? "less" : "more") a day"
        }
    }

    /// What stands behind the typical day, or nil without enough history.
    public static func evidence(
        history: UsageHistory, currentFreeBytes: Int64, now: Date = Date(), calendar: Calendar = .current
    ) -> Evidence? {
        guard let intervals = intervals(history: history, now: now, calendar: calendar),
              let rate = median(intervals.map(\.bytesPerDay)),
              let unadjusted = median(intervals.map { Double($0.change) / $0.days })
        else { return nil }
        let rates = intervals.map(\.bytesPerDay).sorted()
        let quarter = (rates.count - 1) / 4
        let fast = rates[quarter]
        let slow = rates[rates.count - 1 - quarter]
        let falls = intervals.map(\.used).filter { $0 <= -minimumSwingBytes }
        let unexplained = intervals.filter { $0.used >= minimumJumpBytes }.count
        let lastCleanup = intervals.lastIndex { $0.recovered > 0 }
        let after = lastCleanup.map { Array(intervals[($0 + 1)...]) } ?? []
        let wide = slow - fast > max(wideSpreadBytesPerDay, 2 * abs(rate))
        let confidence: ForecastConfidence = if wide && (!falls.isEmpty || unexplained > 0) {
            .low
        } else if wide || lastCleanup != nil || unexplained > 0 {
            .medium
        } else {
            .high
        }
        return Evidence(
            bytesPerDay: rate, unadjustedBytesPerDay: unadjusted,
            recoveredBytes: intervals.reduce(0) { $0 + $1.recovered },
            cleanupDays: intervals.filter { $0.recovered > 0 }.count,
            fastBytesPerDay: fast, slowBytesPerDay: slow, days: intervals.count,
            largeDrawdowns: falls.count, largestDrawdownBytes: falls.map { -$0 }.max(),
            unexplainedRises: unexplained,
            sinceCleanupBytesPerDay: after.count >= minimumDays - 1 ? median(after.map(\.bytesPerDay)) : nil,
            sinceCleanupDays: after.count >= minimumDays - 1 ? Int(after.reduce(0) { $0 + $1.days }.rounded()) : 0,
            soonestDaysUntilFull: wide && fast < -noiseBytesPerDay ? Double(max(0, currentFreeBytes)) / -fast : nil,
            confidence: confidence
        )
    }
}

/// How far the forecast's typical day alone is a fair guide.
public enum ForecastConfidence: String, Sendable {
    /// Days are alike: the typical day is a fair guide.
    case high
    /// The forecast leans on recorded cleanups, or days vary widely.
    case medium
    /// Days vary widely and big falls or unexplained jumps set most of the change.
    case low
}
