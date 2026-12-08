import Foundation

/// What Cursor keeps in its snapshots folder, listed per project or store so its size is explained
/// apart from caches. It's review-only: what removing a snapshot loses, such as an Agent
/// checkpoint or a pending upload, isn't established, so nothing here goes to the Trash. Only
/// folder names, sizes, and modification dates are read, never what's inside the files.
extension CleanupCatalog {
    static let cursorSnapshots = "Library/Application Support/Cursor/snapshots"

    /// The kinds of snapshot folder seen so far, by folder name, with what the list calls each.
    static let cursorSnapshotKinds = ["roots": "Project snapshot", "codebases": "Codebase snapshot",
                                      "stores": "Snapshot store"]

    func cursorSnapshots(_ scan: ScanResult) -> [Candidate] {
        children(of: Self.cursorSnapshots, in: scan) { $0.hasPrefix(".") }.flatMap { kind -> [Candidate] in
            let folder = (kind.path as NSString).lastPathComponent
            guard let label = Self.cursorSnapshotKinds[folder], scan.tree.node(at: kind.path) != nil else {
                // A format Cursor may have added since: listed whole, so its size is still explained.
                return [Candidate(path: kind.path, detail: snapshotDetail("Unrecognized snapshot data", kind.path),
                                  name: folder)]
            }
            return children(of: Self.cursorSnapshots + "/" + folder, in: scan) { $0.hasPrefix(".") }.map { store in
                let name = (store.path as NSString).lastPathComponent
                return Candidate(
                    path: store.path, detail: snapshotDetail(label, store.path),
                    name: Self.snapshotName(name, kind: folder)
                )
            }
        }
    }

    /// "Project snapshot · last changed 3 days ago".
    private func snapshotDetail(_ label: String, _ path: String) -> String {
        var info = stat()
        let isFolder = lstat(path, &info) == 0 && info.st_mode & S_IFMT == S_IFDIR
        let changed = isFolder
            ? CleanupCatalog.files(in: path, recursive: true).map(\.modified).max()
            : Date(timeIntervalSince1970: TimeInterval(info.st_mtimespec.tv_sec))
        return [label, changed.map { "last changed \(Age.phrase(from: $0, to: now))" }]
            .compactMap { $0 }.joined(separator: " · ")
    }

    /// A project's name where the folder carries one: roots are named like `my-app-cd8b6024`.
    /// Codebases and stores are named by an ID that says nothing about the project, so it's shortened.
    static func snapshotName(_ folder: String, kind: String) -> String {
        switch kind {
        case "roots":
            guard let dash = folder.lastIndex(of: "-") else { return folder }
            let suffix = folder[folder.index(after: dash)...]
            let isHash = suffix.count == 8 && suffix.allSatisfy(\.isHexDigit)
            return isHash && dash != folder.startIndex ? String(folder[..<dash]) : folder
        case "codebases":
            return "Codebase " + (folder.split(separator: "-").first.map(String.init) ?? folder)
        default:
            return "Store " + folder
        }
    }
}
