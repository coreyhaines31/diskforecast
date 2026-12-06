import Foundation

public enum Headroom: Sendable, Equatable {
    case unavailable
    case comfortable
    case below(bytes: Int64)
    case approaching(days: Double)

    public static func assess(
        freeBytes: Int64, capacityBytes: Int64, targetBytes: Int64, outlook: Forecast.Outlook
    ) -> Headroom {
        guard capacityBytes > 0, targetBytes > 0, targetBytes < capacityBytes else { return .unavailable }
        if freeBytes < targetBytes { return .below(bytes: targetBytes - max(0, freeBytes)) }
        if case .filling(_, let rate) = outlook, rate.isFinite, rate < 0 {
            let days = Double(freeBytes - targetBytes) / -rate
            if days <= 7 { return .approaching(days: days) }
        }
        return .comfortable
    }

    public var needsAttention: Bool {
        switch self {
        case .below, .approaching: true
        default: false
        }
    }

    public func phrase(targetBytes: Int64) -> String {
        let target = Bytes.format(targetBytes)
        switch self {
        case .unavailable: return "Choose a target smaller than your disk."
        case .comfortable: return "Your \(target) free-space target is covered for the coming week."
        case .below(let bytes): return "Clear about \(Bytes.format(bytes)) to reach your \(target) free-space target."
        case .approaching(let days):
            let when = days < 1 ? "within a day" : "in about \(Int(days.rounded())) days"
            return "At your recent pace, you'll fall below \(target) free \(when)."
        }
    }
}
