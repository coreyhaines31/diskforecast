import Foundation

public struct CleanupPlan: Sendable {
    public let headroom: Headroom
    public let targetBytes: Int64
    public let trashBytes: Int64?
    public let items: [CleanupItem]
    public let tools: [CleanupItem]
    public let remainingBytes: Int64

    public init(
        freeBytes: Int64, capacityBytes: Int64, targetBytes: Int64, outlook: Forecast.Outlook,
        trashBytes: Int64?, items: [CleanupItem]
    ) {
        headroom = Headroom.assess(
            freeBytes: freeBytes, capacityBytes: capacityBytes, targetBytes: targetBytes, outlook: outlook
        )
        self.targetBytes = targetBytes
        self.trashBytes = trashBytes.map { max(0, $0) }
        // A short plan starts with the largest rebuildable categories. Personal files and
        // tool-managed stores never join a batch that moves files to the Trash.
        let candidates = items.filter { $0.group == .safeToClear && $0.action == .trash }
            .sorted { $0.bytes == $1.bytes ? $0.id < $1.id : $0.bytes > $1.bytes }
        var needed: Double = .infinity
        if headroom.needsAttention {
            let weeklyUse: Double
            if case .filling(_, let rate) = outlook, rate.isFinite, rate < 0 {
                weeklyUse = -rate * 7
            } else { weeklyUse = 0 }
            needed = max(0, Double(targetBytes) + weeklyUse - Double(freeBytes) - Double(trashBytes ?? 0))
        }
        var chosen: [CleanupItem] = []
        for item in candidates.prefix(3) where needed > 0 {
            chosen.append(item)
            needed -= Double(item.bytes)
        }
        self.items = chosen
        if needed.isFinite, needed > 0 {
            remainingBytes = needed < Double(Int64.max) ? Int64(needed.rounded(.up)) : .max
        } else { remainingBytes = 0 }
        tools = items.filter {
            if case .useTool = $0.action { return true }
            return false
        }
    }

    public var cleanupBytes: Int64 { items.reduce(0) { $0 + $1.bytes } }
    public var potentialBytes: Int64 { (trashBytes ?? 0) + cleanupBytes }
    public var entries: [CleanupEntry] { items.flatMap(\.entries) }

    public var summary: String {
        var parts: [String] = []
        if let trashBytes, trashBytes > 0 { parts.append("Trash: \(Bytes.format(trashBytes)).") }
        if cleanupBytes > 0 {
            parts.append("Rebuildable files: about \(Bytes.format(cleanupBytes)), recovered after emptying Trash.")
        }
        if parts.isEmpty { parts.append("Review Cleanup and System Data for other ways to make room.") }
        return parts.joined(separator: " ")
    }

    /// Stable across small size changes, but a new category or another 10 GB is a new opportunity.
    public var opportunityKey: String {
        let bucket = potentialBytes / 10_000_000_000
        return items.map(\.id).sorted().joined(separator: ",") + ":\(bucket)"
    }
}
