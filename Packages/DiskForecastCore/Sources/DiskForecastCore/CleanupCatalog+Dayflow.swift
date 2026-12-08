import Foundation

/// Dayflow's screen recordings and timelapses, one entry per day they were recorded, so each day
/// can be looked at and chosen on its own. Only the recordings themselves are listed: Dayflow's
/// database, its backups, and its settings stay, and so does anything recorded today or still
/// being written.
extension CleanupCatalog {
    /// Recordings are video segments; older versions saved screenshots.
    static let dayflowMedia: Set<String> = ["mp4", "mov", "m4v", "jpg", "jpeg", "png", "heic"]
    /// A recording changed this recently may still be being written.
    static let dayflowSettleTime: TimeInterval = 15 * 60

    func dayflowRecordings(_ scan: ScanResult) -> [Candidate] {
        [("recordings", "Recordings"), ("timelapses", "Timelapses")].flatMap { folder, label in
            dayflowDays(in: "Library/Application Support/Dayflow/" + folder, label: label, scan: scan)
        }
    }

    private func dayflowDays(in relative: String, label: String, scan: ScanResult) -> [Candidate] {
        let folder = path(relative)
        guard scan.tree.node(at: folder) != nil else { return [] }
        let calendar = Calendar.current
        let isMedia = { (path: String) in Self.dayflowMedia.contains((path as NSString).pathExtension.lowercased()) }
        // A day is listed once it's over and nothing in it has changed for a while.
        let isDone = { (day: Date, files: [(path: String, modified: Date)]) in
            !calendar.isDate(day, inSameDayAs: now)
                && files.allSatisfy { now.timeIntervalSince($0.modified) >= Self.dayflowSettleTime }
        }
        var found: [Candidate] = []
        // Today's versions keep every segment directly in the folder, named for when it started.
        var loose: [Date: [(path: String, modified: Date)]] = [:]
        for file in Self.files(in: folder, recursive: false) where isMedia(file.path) {
            let day = Self.dayflowDay(fileName: (file.path as NSString).lastPathComponent) ?? file.modified
            loose[calendar.startOfDay(for: day), default: []].append(file)
        }
        for (day, files) in loose where isDone(day, files) {
            let paths = files.map(\.path).sorted()
            found.append(Candidate(
                path: paths[0], detail: dayflowDetail(files: paths.count, day: day),
                name: "\(label) from \(Self.dayflowDate(day))", companions: Array(paths.dropFirst())
            ))
        }
        // Older versions keep one folder per day. One holding anything but recordings stays.
        for child in children(of: relative, in: scan) {
            guard let day = Self.dayflowDay(folderName: (child.path as NSString).lastPathComponent) else { continue }
            let files = Self.files(in: child.path, recursive: true)
            guard !files.isEmpty, files.allSatisfy({ isMedia($0.path) }), isDone(day, files) else { continue }
            found.append(Candidate(
                path: child.path, detail: dayflowDetail(files: files.count, day: day),
                name: "\(label) from \(Self.dayflowDate(day))"
            ))
        }
        return found
    }

    /// "312 files, 2 months ago"
    private func dayflowDetail(files: Int, day: Date) -> String {
        "\(files) \(files == 1 ? "file" : "files"), \(Age.phrase(from: day, to: now))"
    }

    static func dayflowDate(_ day: Date) -> String {
        day.formatted(.dateTime.year().month(.abbreviated).day())
    }

    /// The day a segment named like 20261003_101500123.mp4 was recorded.
    static func dayflowDay(fileName: String) -> Date? {
        let digits = fileName.prefix(8)
        guard digits.count == 8, digits.allSatisfy(\.isASCII), digits.allSatisfy(\.isNumber),
              let year = Int(digits.prefix(4)), let month = Int(digits.dropFirst(4).prefix(2)),
              let day = Int(digits.suffix(2))
        else { return nil }
        return validDay(year: year, month: month, day: day)
    }

    /// The day of a folder named like 2026-10-03.
    static func dayflowDay(folderName: String) -> Date? {
        let parts = folderName.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        return validDay(year: year, month: month, day: day)
    }

    private static func validDay(year: Int, month: Int, day: Int) -> Date? {
        let components = DateComponents(year: year, month: month, day: day)
        guard components.isValidDate(in: Calendar.current) else { return nil }
        return Calendar.current.date(from: components)
    }
}
