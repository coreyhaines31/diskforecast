import Foundation

public enum AutomaticMaintenance {
    public static let categories: [(id: String, title: String)] = [
        ("idle-build-output", "Build output not in use"),
        ("xcode-derived-data", "Xcode DerivedData"),
        ("logs", "Logs")
    ]

    public static func isDue(
        enabled: Bool, selected: Set<String>, scannedAt: Date?, lastRun: Date?,
        isInactiveAndPluggedIn: Bool, now: Date = Date()
    ) -> Bool {
        guard enabled, !selected.isEmpty, isInactiveAndPluggedIn, let scannedAt,
              now.timeIntervalSince(scannedAt) >= 0, now.timeIntervalSince(scannedAt) < 300 else { return false }
        return lastRun.map { now.timeIntervalSince($0) >= 7 * 86_400 } ?? true
    }

    public static func candidates(in items: [CleanupItem], selected: Set<String>) -> [CleanupEntry] {
        let allowed = Set(categories.map(\.id)).intersection(selected)
        return items.filter { allowed.contains($0.id) && $0.group == .safeToClear && $0.action == .trash }
            .flatMap { item in
                item.entries.map { entry in
                    guard item.id == "xcode-derived-data", entry.companions.isEmpty,
                          entry.original == nil, !entry.finishedWorktree else { return entry }
                    return CleanupEntry(path: entry.path, bytes: entry.bytes, name: entry.name,
                                        rebuildable: .derivedData)
                }
            }
            .filter { $0.companions.isEmpty && $0.original == nil && !$0.finishedWorktree }
    }

    /// A folder's own date misses writes deep inside it. Unattended cleanup requires every
    /// entry to be old, readable, and on the same device. Unknown or oversized trees stay.
    public static func hasBeenIdle(_ path: String, days: Int, now: Date = Date()) -> Bool {
        guard days >= 1, URL(filePath: path).lastPathComponent != ".git" else { return false }
        let cutoff = now.addingTimeInterval(-Double(days) * 86_400)
        var root = stat()
        guard lstat(path, &root) == 0, isOld(root, before: cutoff),
              root.st_mode & S_IFMT != S_IFLNK else { return false }
        if root.st_mode & S_IFMT != S_IFDIR { return root.st_mode & S_IFMT == S_IFREG }
        var readable = true
        guard let walk = FileManager.default.enumerator(
            at: URL(filePath: path), includingPropertiesForKeys: nil, options: [],
            errorHandler: { _, _ in readable = false; return false }
        ) else { return false }
        let deadline = Date().addingTimeInterval(5)
        var count = 0
        for case let url as URL in walk {
            // An unattended run leaves every nested checkout, even beyond the build-folder
            // guard's bounded search and even when it might be a clean package-manager clone.
            guard url.lastPathComponent != ".git" else { return false }
            count += 1
            guard count <= 100_000, Date() < deadline else { return false }
            var info = stat()
            guard lstat(url.path, &info) == 0, info.st_dev == root.st_dev,
                  isOld(info, before: cutoff) else { return false }
            let kind = info.st_mode & S_IFMT
            if kind == S_IFLNK { walk.skipDescendants() }
            if kind != S_IFDIR && kind != S_IFREG && kind != S_IFLNK { return false }
        }
        return readable
    }

    private static func isOld(_ info: stat, before cutoff: Date) -> Bool {
        // Metadata changes count too: newly copied old files must wait their own inactivity period.
        let latest = max(info.st_mtimespec.tv_sec, info.st_ctimespec.tv_sec)
        return Date(timeIntervalSince1970: Double(latest)) < cutoff
    }
}
