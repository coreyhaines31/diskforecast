import Darwin
import Foundation

/// Measures a few cleanup list entries again, so an urgent cleanup can work from current sizes
/// without waiting for a whole scan of the home folder. Only what's already on the list can be
/// named, and moving anything still goes through the same checks as always.
public enum CleanupRefresh {
    /// The entries `targets` name: item IDs, or paths of entries on the list. Unlike `trash`, items
    /// reclaimed with a tool or an app can be named too, since measuring changes nothing.
    public static func entries(
        for targets: [String], in items: [CleanupItem], home: String
    ) throws(CLIUsageError) -> [CleanupEntry] {
        var entries: [CleanupEntry] = []
        for target in targets {
            let path = target == "~" || target.hasPrefix("~/") ? home + target.dropFirst() : target
            let trimmed = path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
            let found = items.first { $0.id == target }?.entries
                ?? items.flatMap(\.entries).filter { $0.path == trimmed }
            guard !found.isEmpty else {
                throw CLIUsageError(
                    "\(target) isn't on the cleanup list. Run diskforecast cleanup to see what's there."
                )
            }
            entries.append(contentsOf: found.filter { !entries.contains($0) })
        }
        return entries
    }

    /// What each entry takes up now, with what goes to the Trash with it, by path. An entry that's
    /// gone is left out.
    public static func measure(
        _ entries: [CleanupEntry], size: (String) -> Int64? = allocatedSize(of:)
    ) -> [String: Int64] {
        var sizes: [String: Int64] = [:]
        for entry in entries {
            guard let own = size(entry.path) else { continue }
            sizes[entry.path] = own + entry.companions.reduce(0) { $0 + (size($1) ?? 0) }
        }
        return sizes
    }

    /// The list with the `measured` entries at their new sizes. Entries measured but missing from
    /// `sizes` are gone, so they come off the list, along with any item left empty.
    public static func applying(
        _ sizes: [String: Int64], measured: Set<String>, to items: [CleanupItem]
    ) -> [CleanupItem] {
        items.compactMap { item in
            let entries: [CleanupEntry] = item.entries.compactMap { entry in
                guard measured.contains(entry.path) else { return entry }
                guard let bytes = sizes[entry.path] else { return nil }
                return CleanupEntry(
                    path: entry.path, bytes: bytes, detail: entry.detail, name: entry.name,
                    companions: entry.companions, pullRequest: entry.pullRequest, original: entry.original,
                    rebuildable: entry.rebuildable, finishedWorktree: entry.finishedWorktree, date: entry.date
                )
            }
            guard !entries.isEmpty else { return nil }
            return CleanupItem(
                id: item.id, title: item.title, explanation: item.explanation,
                group: item.group, action: item.action, entries: entries
            )
        }
    }

    /// What a file or folder takes up on disk, counted the way a scan counts it. Nil when it's gone.
    public static func allocatedSize(of path: String) -> Int64? {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        guard info.st_mode & S_IFMT == S_IFDIR else { return Int64(info.st_blocks) * 512 }
        let options = DiskScanner.Options(root: URL(filePath: path), priority: .userInitiated)
        return DiskScanner(options: options).scanBlocking().tree.totalSize
    }
}
