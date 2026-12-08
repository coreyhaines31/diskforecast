import Foundation

/// Which repository a checkout belongs to, as git itself says, never guessed from folder names.
public struct RepositoryIdentity: Sendable, Equatable {
    /// The checkout's own git folder: `.git`, or a worktree's records inside the repository.
    public var gitDirectory: String
    /// The repository's shared git folder, which every worktree of it points into.
    public var commonDirectory: String
    /// The first commit in its history, shared by every clone and copy of the repository. Nil in a
    /// repository with no commits yet.
    public var rootCommit: String?

    public init(gitDirectory: String, commonDirectory: String, rootCommit: String?) {
        self.gitDirectory = gitDirectory
        self.commonDirectory = commonDirectory
        self.rootCommit = rootCommit
    }

    /// A worktree made with `git worktree add`, whose git folder is inside another checkout's.
    public var isWorktree: Bool { gitDirectory != commonDirectory }

    /// What clones and copies of one repository share: its first commit, or, before there's one,
    /// its git folder.
    public var repositoryKey: String { rootCommit.map { "root:" + $0 } ?? "git:" + commonDirectory }

    /// Asks git about the checkout at `path`, with the same safety settings as `GitState`. Nil when
    /// git isn't installed or the folder isn't a checkout.
    public static func read(at path: String) -> RepositoryIdentity? {
        let arguments = ["rev-parse", "--path-format=absolute", "--git-dir", "--git-common-dir"]
        guard let lines = GitState.run(arguments, in: path)?.split(separator: "\n"), lines.count == 2 else {
            return nil
        }
        // A repository can have more than one first commit after merging in another history.
        let roots = GitState.run(["rev-list", "--max-parents=0", "HEAD"], in: path)?
            .split(separator: "\n").map(String.init).sorted()
        return RepositoryIdentity(
            gitDirectory: Trasher.resolved(String(lines[0])), commonDirectory: Trasher.resolved(String(lines[1])),
            rootCommit: roots?.first
        )
    }
}
