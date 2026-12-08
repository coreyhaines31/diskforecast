import Foundation

/// `diskforecast cloud-storage`: what ~/Library/CloudStorage holds, which scans never enter. Nothing
/// listed here is on the cleanup list, so `diskforecast trash` can't move it.
public struct CLICloudStorage: Codable, Equatable, Sendable {
    public var folder: String
    /// Why scans and usage totals leave the folder out.
    public var exclusion: String
    public var inspectedAt: Date
    public var folders: [CLICloudStorageFolder]
    /// What it takes to remove anything here.
    public var removal: String

    public init(folder: String, inspectedAt: Date, candidates: [CloudStorageCandidate]) {
        self.folder = folder
        exclusion = CloudStorageInspector.exclusion
        self.inspectedAt = inspectedAt
        folders = candidates.map(CLICloudStorageFolder.init)
        removal = "Disk Forecast never moves anything here. A folder's name, or looking like an archive, doesn't "
            + "make it safe to remove: review what's in it, and confirm a verified copy exists elsewhere, before "
            + "removing anything yourself. Manage a live provider's files in its own app."
    }
}

public struct CLICloudStorageFolder: Codable, Equatable, Sendable {
    public struct ContentType: Codable, Equatable, Sendable {
        public var title: String
        public var count: Int
        public var bytes: Int64
    }

    public struct ReadOnlyFolder: Codable, Equatable, Sendable {
        public var path: String
        /// Like 0500.
        public var mode: String
        public var ownedByYou: Bool
        /// A narrowly scoped fix, described only, that puts the original mode back afterward.
        public var remedy: String
    }

    public var path: String
    /// liveProvider, placeholders, or localArchive.
    public var kind: String
    public var explanation: String
    /// Stored on this Mac, with clones and hard links inside counted once. Nil for a live provider,
    /// which isn't listed into.
    public var localBytes: Int64?
    /// Of `localBytes`, what clones or hard links share, possibly with files elsewhere, so removing
    /// the folder frees less.
    public var sharedBytes: Int64?
    public var localFiles: Int?
    public var onlineOnlyFiles: Int?
    /// What the online-only files would take if downloaded. None of it is on this Mac.
    public var onlineOnlyBytes: Int64?
    public var newestModified: Date?
    /// Recognized app and project types, largest first.
    public var types: [ContentType]
    /// Folders that can't be written, which stops the Trash from moving what's in them.
    public var readOnlyFolders: [ReadOnlyFolder]?
    public var readOnlyFolderCount: Int?
    public var unreadableFolders: Int?

    public init(_ candidate: CloudStorageCandidate) {
        path = candidate.path
        kind = candidate.kind.rawValue
        explanation = switch candidate.kind {
        case .liveProvider:
            "A cloud provider manages this folder now, so it isn't looked inside and its sync state is left as is. "
                + "Make files online-only or remove them in the provider's own app."
        case .placeholders:
            "No provider reports managing this folder, but it holds online-only files, so a provider still has a "
                + "hand in it. Only what's stored locally is counted; online-only files weren't downloaded."
        case .localArchive:
            "No provider manages this folder and everything in it is stored on this Mac, like a copy left behind "
                + "when a provider moved its files. It may still be the only copy."
        }
        localBytes = candidate.localBytes
        sharedBytes = candidate.sharedBytes
        localFiles = candidate.localFiles
        onlineOnlyFiles = candidate.onlineOnlyFiles
        onlineOnlyBytes = candidate.onlineOnlyBytes
        newestModified = candidate.newestModified
        types = candidate.types.map { ContentType(title: $0.title, count: $0.count, bytes: $0.bytes) }
        readOnlyFolders = candidate.readOnlyFolders.isEmpty ? nil : candidate.readOnlyFolders.map {
            ReadOnlyFolder(
                path: $0.path, mode: "0" + String($0.mode & 0o7777, radix: 8), ownedByYou: $0.ownedByYou,
                remedy: $0.remedy
            )
        }
        readOnlyFolderCount = candidate.readOnlyFolderCount > 0 ? candidate.readOnlyFolderCount : nil
        unreadableFolders = candidate.unreadableFolders > 0 ? candidate.unreadableFolders : nil
    }
}
