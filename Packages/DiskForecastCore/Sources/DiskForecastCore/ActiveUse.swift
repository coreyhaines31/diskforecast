import Foundation

/// Which parts of the cleanup entries about to go to the Trash a running program is using, and
/// which can go now without quitting anything. A preview and a trash run work this out the same
/// way; the run asks again right before it moves anything, and `Trasher` checks each path once more
/// as it moves it. Nothing here stops a program.
public struct ActiveUse: Sendable {
    /// Something that can go now: a whole entry, or a folder inside one that's partly in use.
    public struct Part: Sendable, Equatable {
        public let path: String
        public let bytes: Int64
        /// The listed entry it's in, when it's only part of one.
        public let within: String?
    }

    /// Something a running program is using, which stays where it is.
    public struct Blocked: Sendable {
        public let path: String
        public let bytes: Int64
        /// The listed entry it's in, when it's only part of one.
        public let within: String?
        public let programs: [OpenFiles.Program]
    }

    public var eligible: [Part] = []
    public var blocked: [Blocked] = []

    public var eligibleBytes: Int64 { eligible.reduce(0) { $0 + $1.bytes } }
    public var blockedBytes: Int64 { blocked.reduce(0) { $0 + $1.bytes } }

    /// Folders, relative to the home folder, where every folder inside is a separate download, so
    /// the ones nothing is using can go while a program runs from another. npx keeps one folder per
    /// package it ran, and an MCP server keeps running from its own.
    static let separateDownloads = [".npm/_npx"]

    /// Checks `entries` against what's running. `size` gives what a folder inside an entry holds,
    /// usually from the last scan; nil measures it.
    public static func check(
        _ entries: [CleanupEntry], openFiles: OpenFiles, home: String, size: (String) -> Int64? = { _ in nil }
    ) -> ActiveUse {
        var use = ActiveUse()
        let splittable = Set(separateDownloads.map { home + "/" + $0 })
        for entry in entries {
            let users = ([entry.path] + entry.companions).flatMap { openFiles.users(of: Trasher.resolved($0)) }
            guard !users.isEmpty else {
                use.eligible.append(Part(path: entry.path, bytes: entry.bytes, within: nil))
                continue
            }
            let root = Trasher.resolved(entry.path)
            // A program with the folder itself open, or running from it directly, uses all of it.
            let usesRoot = users.contains { $0.paths.contains(root) }
            guard splittable.contains(entry.path), entry.companions.isEmpty, !usesRoot,
                  let names = try? FileManager.default.contentsOfDirectory(atPath: entry.path)
            else {
                use.blocked.append(Blocked(path: entry.path, bytes: entry.bytes, within: nil, programs: unique(users)))
                continue
            }
            for name in names.sorted() {
                let path = entry.path + "/" + name
                let bytes = size(path) ?? measure(path)
                let users = openFiles.users(of: Trasher.resolved(path))
                if users.isEmpty {
                    use.eligible.append(Part(path: path, bytes: bytes, within: entry.path))
                } else {
                    use.blocked.append(Blocked(path: path, bytes: bytes, within: entry.path, programs: unique(users)))
                }
            }
        }
        return use
    }

    /// What to move when only what nothing is using should go: whole entries as they were listed,
    /// with their companions and checks, and the free folders of an entry that's partly in use.
    public func inactiveEntries(of entries: [CleanupEntry]) -> [CleanupEntry] {
        eligible.compactMap { part in
            guard part.within != nil else { return entries.first { $0.path == part.path } }
            return CleanupEntry(path: part.path, bytes: part.bytes)
        }
    }

    /// One of each program, by process.
    private static func unique(_ programs: [OpenFiles.Program]) -> [OpenFiles.Program] {
        var seen = Set<pid_t>()
        return programs.filter { $0.pid == 0 || seen.insert($0.pid).inserted }
    }

    /// The bytes a file or folder takes on disk, without following links.
    static func measure(_ path: String) -> Int64 {
        var info = stat()
        guard lstat(path, &info) == 0 else { return 0 }
        guard info.st_mode & S_IFMT == S_IFDIR else { return Int64(info.st_blocks) * 512 }
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey]
        guard let files = FileManager.default.enumerator(at: URL(filePath: path), includingPropertiesForKeys: keys)
        else { return 0 }
        var total: Int64 = 0
        for case let file as URL in files {
            total += Int64((try? file.resourceValues(forKeys: Set(keys)))?.totalFileAllocatedSize ?? 0)
        }
        return total
    }
}
