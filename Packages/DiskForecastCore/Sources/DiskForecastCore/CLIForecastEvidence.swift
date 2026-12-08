import Foundation

/// `status`: what stands behind the forecast's typical day, so a cleanup isn't read as the disk
/// filling more slowly. All rates are bytes a day, negative while the disk is filling. `CLIStatus`
/// carries it as `forecastEvidence`: nil before there's a forecast, and from apps older than it.
public struct CLIForecastEvidence: Codable, Equatable, Sendable {
    /// high, medium, or low: how far the typical day alone is a fair guide.
    public var confidence: String
    /// The typical day if recorded cleanups counted as the disk filling more slowly.
    public var unadjustedBytesPerDay: Double
    /// What cleanups measurably got back over the last two weeks, left out of `bytesPerDay`.
    public var recoveredBytes: Int64
    public var cleanupDays: Int
    /// The middle half of days runs from the faster pace to the slower one.
    public var fastBytesPerDay: Double
    public var slowBytesPerDay: Double
    public var days: Int
    public var largeDrawdowns: Int
    public var largestDrawdownBytes: Int64?
    /// Big rises no recorded cleanup explains. They stay in the pace.
    public var unexplainedRises: Int
    public var sinceCleanupBytesPerDay: Double?
    public var sinceCleanupDays: Int?
    /// When the disk would be full at the pace of the faster days, when days vary widely.
    public var soonestDaysUntilFull: Double?
    public var notes: [String]

    public init(_ evidence: Forecast.Evidence) {
        confidence = evidence.confidence.rawValue
        unadjustedBytesPerDay = evidence.unadjustedBytesPerDay
        recoveredBytes = evidence.recoveredBytes
        cleanupDays = evidence.cleanupDays
        fastBytesPerDay = evidence.fastBytesPerDay
        slowBytesPerDay = evidence.slowBytesPerDay
        days = evidence.days
        largeDrawdowns = evidence.largeDrawdowns
        largestDrawdownBytes = evidence.largestDrawdownBytes
        unexplainedRises = evidence.unexplainedRises
        sinceCleanupBytesPerDay = evidence.sinceCleanupBytesPerDay
        sinceCleanupDays = evidence.sinceCleanupBytesPerDay == nil ? nil : evidence.sinceCleanupDays
        soonestDaysUntilFull = evidence.soonestDaysUntilFull
        notes = evidence.notes
    }
}
