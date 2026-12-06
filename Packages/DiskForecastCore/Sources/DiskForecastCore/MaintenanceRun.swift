import Foundation

public struct MaintenanceRun: Codable, Sendable, Identifiable {
    public struct Move: Codable, Sendable {
        public let source: String
        public let trash: String?
    }

    public let id: UUID
    public let date: Date
    public let bytes: Int64
    public let moves: [Move]
    public let notes: [String]

    public init(report: Trasher.Report, skipped: Int, at date: Date = Date()) {
        id = UUID()
        self.date = date
        bytes = report.movedBytes
        moves = report.moved.map { Move(source: $0, trash: report.inTrash[$0]) }
        notes = (skipped > 0 ? ["Left \(skipped) items that were recently changed or couldn't be checked."] : [])
            + report.failureLines()
    }

    public var summary: String {
        moves.isEmpty ? "Nothing moved" : "Moved \(Bytes.format(bytes)) to Trash"
    }

    public static func load(from file: URL) -> [MaintenanceRun] {
        guard let data = try? Data(contentsOf: file),
              let runs = try? JSONDecoder().decode([MaintenanceRun].self, from: data) else { return [] }
        return runs
    }

    public static func save(_ runs: [MaintenanceRun], to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(Array(runs.prefix(30))).write(to: file, options: .atomic)
    }
}
