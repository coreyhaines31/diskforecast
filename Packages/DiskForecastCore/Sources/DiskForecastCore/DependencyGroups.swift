import Darwin
import Foundation
import os

/// Build and dependency folders grouped by the repository they belong to, the checkout they're in,
/// and the folder holding that checkout, so the same install repeated across worktrees and copies
/// shows as one cost. Which repository a checkout belongs to comes from git, its shared git folder
/// and its first commit, never from folder names. Sizes are the scan's, as the cleanup list counts
/// them: shared storage once, at the first link the scan met, and no folder twice. A checkout's own
/// size isn't added, so its dependency folders are never counted again inside it.
public struct DependencyGroups: Sendable, Equatable {
    public enum CheckoutKind: String, Codable, Sendable {
        /// The repository's own clone: the one its worktrees point into, or else the oldest.
        case primary
        /// Made with `git worktree add`; its git folder is inside the primary's.
        case worktree
        /// Another clone, or a copied folder, of the same repository, with a git folder of its own.
        case copy
        /// Not in a git checkout, so which repository it is isn't known.
        case unversioned
    }

    public struct Folder: Sendable, Equatable {
        public let path: String
        public let kind: ArtifactKind
        public let bytes: Int64
        /// Why a rebuild or reinstall wouldn't bring it all back, when that's so.
        public let held: String?
        /// Programs using it now. It stays while they run.
        public let usedBy: [String]
    }

    public struct Checkout: Sendable, Equatable {
        public let path: String
        public var kind: CheckoutKind
        /// The folder the checkout sits in, like ~/tmp/migration.
        public let workspace: String
        public let folders: [Folder]
        /// The last commit, checkout, or agent conversation there. Nil when that isn't known.
        public let lastWorkedIn: Date?
        /// The newest change directly in its projects, from file dates, which installs touch too.
        public let lastChanged: Date
        /// Changed files or unpushed commits only here, in words. Nil when there are none.
        public let localWork: String?

        public var bytes: Int64 { folders.reduce(0) { $0 + $1.bytes } }
    }

    public struct Repository: Sendable, Equatable {
        /// The first commit, shared by every clone and copy, or the checkout's path when unknown.
        public let key: String
        public let name: String
        public var checkouts: [Checkout]

        public var bytes: Int64 { checkouts.reduce(0) { $0 + $1.bytes } }
        /// What every checkout but the biggest adds: the repeated cost of the extra environments.
        public var repeatedBytes: Int64 { bytes - (checkouts.map(\.bytes).max() ?? 0) }
    }

    /// Largest first.
    public let repositories: [Repository]

    public init(repositories: [Repository]) {
        self.repositories = repositories.sorted { $0.bytes != $1.bytes ? $0.bytes > $1.bytes : $0.key < $1.key }
    }
}

/// Works out `DependencyGroups` from a scan. Each part that asks git is swappable for tests.
public struct DependencyGrouping: Sendable {
    let identity: @Sendable (String) -> RepositoryIdentity?
    let gitState: @Sendable (String) -> GitState?
    let activity: @Sendable ([String]) -> [String: Date]
    let hold: @Sendable (ArtifactFinding, [String]) -> BuildFolderHold?

    public init(
        identity: @escaping @Sendable (String) -> RepositoryIdentity? = RepositoryIdentity.read(at:),
        gitState: @escaping @Sendable (String) -> GitState? = GitState.read(at:),
        activity: @escaping @Sendable ([String]) -> [String: Date] = { roots in
            let conversations = ProjectActivity.conversations(in: NSHomeDirectory() + "/.claude/projects")
            return ProjectActivity.last(for: roots, conversations: conversations)
        },
        hold: @escaping @Sendable (ArtifactFinding, [String]) -> BuildFolderHold? = {
            BuildFolderHold.check(folder: $0.path, kind: $0.kind, checkouts: $1)
        }
    ) {
        self.identity = identity
        self.gitState = gitState
        self.activity = activity
        self.hold = hold
    }

    private struct Lookup {
        var identity: RepositoryIdentity?
        var state: GitState?
    }

    /// Groups the scan's build and dependency folders. Asks git a few times per checkout, side by
    /// side, so call it off the main thread.
    public func groups(_ scan: ScanResult, openFiles: OpenFiles) -> DependencyGroups {
        let artifacts = Self.outermost(scan.artifacts)
        let roots = Dictionary(artifacts.map { artifact in
            (artifact.path, ProjectActivity.repositoryRoot(of: artifact.projectPath) ?? artifact.projectPath)
        }) { first, _ in first }
        let paths = Set(roots.values).sorted()
        let lookups = lookUp(paths)
        let worked = activity(paths)
        let byRoot = Dictionary(grouping: artifacts) { roots[$0.path] ?? $0.projectPath }
        var repositories: [String: DependencyGroups.Repository] = [:]
        for root in paths {
            let lookup = lookups[root] ?? Lookup()
            let folders = (byRoot[root] ?? []).map { folder($0, scan: scan, openFiles: openFiles) }
            let checkout = DependencyGroups.Checkout(
                path: root, kind: Self.kind(lookup.identity), workspace: (root as NSString).deletingLastPathComponent,
                folders: folders.sorted { $0.bytes > $1.bytes }, lastWorkedIn: worked[root],
                lastChanged: (byRoot[root] ?? []).map(\.projectModified).max() ?? .distantPast,
                localWork: Self.localWork(lookup)
            )
            let key = lookup.identity?.repositoryKey ?? "path:" + root
            let name = lookup.identity.map { Self.name(ofCommonDirectory: $0.commonDirectory) }
                ?? (root as NSString).lastPathComponent
            repositories[key, default: .init(key: key, name: name, checkouts: [])].checkouts.append(checkout)
        }
        return DependencyGroups(repositories: repositories.values.map { repository in
            var repository = repository
            Self.markPrimary(&repository, identities: lookups.compactMapValues(\.identity))
            repository.checkouts.sort { $0.bytes != $1.bytes ? $0.bytes > $1.bytes : $0.path < $1.path }
            return repository
        })
    }

    private func folder(
        _ artifact: ArtifactFinding, scan: ScanResult, openFiles: OpenFiles
    ) -> DependencyGroups.Folder {
        let nested = scan.nestedRepositories.filter { $0 == artifact.path || $0.hasPrefix(artifact.path + "/") }
        var users: [String] = []
        for program in openFiles.users(of: Trasher.resolved(artifact.path)) where !users.contains(program.name) {
            users.append(program.name)
        }
        return DependencyGroups.Folder(
            path: artifact.path, kind: artifact.kind, bytes: scan.size(of: artifact),
            held: hold(artifact, nested)?.reason, usedBy: users
        )
    }

    /// Asks git about each checkout, a few at a time.
    private func lookUp(_ paths: [String]) -> [String: Lookup] {
        let found = OSAllocatedUnfairLock(initialState: [String: Lookup]())
        DispatchQueue.concurrentPerform(iterations: paths.count) { index in
            let identity = identity(paths[index])
            let lookup = Lookup(identity: identity, state: identity == nil ? nil : gitState(paths[index]))
            found.withLock { $0[paths[index]] = lookup }
        }
        return found.withLock { $0 }
    }

    private static func kind(_ identity: RepositoryIdentity?) -> DependencyGroups.CheckoutKind {
        guard let identity else { return .unversioned }
        return identity.isWorktree ? .worktree : .copy
    }

    private static func localWork(_ lookup: Lookup) -> String? {
        guard lookup.identity != nil else { return nil }
        guard let state = lookup.state else { return "unknown" }
        return state.isClean ? nil : state.summary
    }

    /// Of a repository's own clones, the one its worktrees point into is the primary; when none
    /// do, the one whose git folder was made first. The rest are copies.
    static func markPrimary(_ repository: inout DependencyGroups.Repository, identities: [String: RepositoryIdentity]) {
        let clones = repository.checkouts.indices.filter { repository.checkouts[$0].kind == .copy }
        guard !clones.isEmpty else { return }
        let hosts = repository.checkouts.compactMap { identities[$0.path] }.filter(\.isWorktree).map(\.commonDirectory)
        func rank(_ index: Int) -> (worktrees: Int, created: Double) {
            let git = identities[repository.checkouts[index].path]?.gitDirectory ?? ""
            var info = stat()
            let created = lstat(git, &info) == 0 ? Double(info.st_birthtimespec.tv_sec) : .greatestFiniteMagnitude
            return (hosts.filter { $0 == git }.count, created)
        }
        let primary = clones.min { one, other in
            let (first, second) = (rank(one), rank(other))
            if first.worktrees != second.worktrees { return first.worktrees > second.worktrees }
            if first.created != second.created { return first.created < second.created }
            return repository.checkouts[one].path < repository.checkouts[other].path
        }
        if let primary { repository.checkouts[primary].kind = .primary }
    }

    /// "app" for /code/app/.git or /srv/app.git.
    static func name(ofCommonDirectory directory: String) -> String {
        let last = (directory as NSString).lastPathComponent
        if last == ".git" { return ((directory as NSString).deletingLastPathComponent as NSString).lastPathComponent }
        return last.hasSuffix(".git") ? String(last.dropLast(4)) : last
    }

    /// Build folders not inside another, so none is counted twice.
    static func outermost(_ artifacts: [ArtifactFinding]) -> [ArtifactFinding] {
        let paths = Set(artifacts.map(\.path))
        return artifacts.filter { artifact in
            var parent = (artifact.path as NSString).deletingLastPathComponent
            while parent.count > 1 {
                if paths.contains(parent) { return false }
                parent = (parent as NSString).deletingLastPathComponent
            }
            return true
        }
    }
}
