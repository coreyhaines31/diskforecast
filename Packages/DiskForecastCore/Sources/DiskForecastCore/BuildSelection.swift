import Foundation

/// A folder or file picked inside a build folder on the cleanup list, like `.next/server` while a
/// dev server keeps using `.next/dev`. Only a folder listed as rebuildable can be picked from, and
/// only what's really inside it: no `..`, no links, nothing git tracks, and no source or config
/// file. So `diskforecast trash` still can't reach anything the list doesn't offer.
public struct BuildSelection: Sendable {
    public let path: String
    /// The listed build folder it's in.
    public let root: CleanupEntry
    public let bytes: Int64
    private let device: dev_t
    private let inode: ino_t

    /// What goes to the Trash.
    public var entry: CleanupEntry {
        CleanupEntry(path: path, bytes: bytes, name: root.name + path.dropFirst(root.path.count))
    }

    /// The selection `target` names inside a listed build folder. Nil when it isn't strictly inside
    /// one, so it's matched against the list as usual. Throws when it is, but can't be picked.
    /// `size` gives what it holds, usually from the last scan; nil measures it.
    public static func select(
        _ target: String, in items: [CleanupItem], home: String, size: (String) -> Int64? = { _ in nil }
    ) throws(CLIUsageError) -> BuildSelection? {
        let expanded = target == "~" || target.hasPrefix("~/") ? home + target.dropFirst() : target
        let path = expanded.count > 1 && expanded.hasSuffix("/") ? String(expanded.dropLast()) : expanded
        let listed = items.flatMap(\.entries)
        guard !items.contains(where: { $0.id == target }), !listed.contains(where: { $0.path == path }) else {
            return nil
        }
        let roots = items.filter { if case .trash = $0.action { true } else { false } }.flatMap(\.entries)
            .filter { $0.rebuildable != nil && path.hasPrefix($0.path + "/") }
        guard let root = roots.max(by: { $0.path.count < $1.path.count }) else { return nil }
        let selection = try check(path, in: root)
        return BuildSelection(
            path: path, root: root, bytes: size(path) ?? ActiveUse.measure(path), device: selection.st_dev,
            inode: selection.st_ino
        )
    }

    /// Whether it's still the same file or folder, at the same place, as when it was checked.
    public func isUnchanged() -> Bool {
        var info = stat()
        return lstat(path, &info) == 0 && info.st_dev == device && info.st_ino == inode
            && Trasher.resolved(path) == Trasher.resolved(root.path) + path.dropFirst(root.path.count)
    }

    private static func check(_ path: String, in root: CleanupEntry) throws(CLIUsageError) -> stat {
        let name = (path as NSString).lastPathComponent
        let inside = path.dropFirst(root.path.count + 1).split(separator: "/", omittingEmptySubsequences: false)
        guard !inside.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) else {
            throw CLIUsageError("\(path) has to name a place inside \(root.path) directly, without . or ..")
        }
        var info = stat()
        guard lstat(path, &info) == 0 else { throw CLIUsageError("\(path) isn't there.") }
        // A link anywhere on the way could lead out of the build folder.
        guard Trasher.resolved(path) == Trasher.resolved(root.path) + "/" + inside.joined(separator: "/") else {
            throw CLIUsageError("\(path) is or goes through a link, so it can't be picked from \(root.name).")
        }
        if isSourceOrConfig(name) {
            throw CLIUsageError("\(name) looks like source or config, not build output, so it stays.")
        }
        let folder = (path as NSString).deletingLastPathComponent
        if GitState.executable != nil, GitState.isInsideRepository(folder) {
            switch GitState.standing(of: name, in: folder) {
            case .ignored: break
            case .tracked: throw CLIUsageError("\(path) has files git tracks, so it stays.")
            case .untracked: throw CLIUsageError("\(path) isn't ignored by git, so it stays.")
            case nil: throw CLIUsageError("\(path) couldn't be checked with git, so it stays.")
            }
        }
        if let kind = root.rebuildable, let hold = BuildFolderHold.recheck(folder: root.path, kind: kind) {
            throw CLIUsageError("\(root.path) \(hold.sentence), so nothing in it is picked.")
        }
        return info
    }

    /// Names a project writes by hand. Build output is compiled, bundled, or cached, not these.
    static func isSourceOrConfig(_ name: String) -> Bool {
        let lower = name.lowercased()
        let ext = (lower as NSString).pathExtension
        return lower.hasPrefix(".env") || lower.contains(".config.") || configNames.contains(lower)
            || sourceExtensions.contains(ext)
    }

    static let configNames: Set<String> = [
        "package.json", "package-lock.json", "pnpm-lock.yaml", "yarn.lock", "bun.lockb", "tsconfig.json",
        "makefile", "dockerfile", "gemfile", "podfile", "package.swift", "cargo.toml", "pyproject.toml",
        ".gitignore", ".npmrc"
    ]

    static let sourceExtensions: Set<String> = [
        "ts", "tsx", "jsx", "mts", "cts", "vue", "svelte", "astro", "swift", "rs", "py", "go", "rb", "java",
        "kt", "c", "h", "cc", "cpp", "m", "mm", "cs", "ex", "exs", "zig", "toml", "yaml", "yml", "env"
    ]
}
