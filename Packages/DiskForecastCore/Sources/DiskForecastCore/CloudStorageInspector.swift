import Darwin
import Foundation

/// Looks at what's kept in ~/Library/CloudStorage, which the home folder scan never enters, using
/// metadata only. A folder a cloud provider manages now is left alone: it isn't listed into, so its
/// sync state and online-only files stay as they are. Any other folder, like one left behind when a
/// provider moved its files, is walked to see what it stores locally. No file is ever opened or read,
/// and listing runs with materializing turned off, so nothing online-only is downloaded.
public enum CloudStorageInspector {
    /// Why the home folder scan leaves the folder out.
    public static let exclusion = "Disk Forecast's scans skip ~/Library/CloudStorage: each cloud drive there "
        + "(Google Drive, Dropbox, OneDrive, iCloud Drive kept by a provider) asks for its own permission, and most "
        + "of their files live online, so its size isn't in usage totals or the cleanup list. "
        + "Folders a provider no longer manages can still hold a lot locally; diskforecast cloud-storage looks "
        + "inside those, reading only file sizes and flags."

    /// Package folders recognized by their extension, with what to call them.
    public static let contentTypes: [String: String] = [
        "band": "GarageBand projects",
        "logicx": "Logic Pro projects",
        "fcpbundle": "Final Cut Pro libraries",
        "imovielibrary": "iMovie libraries",
        "photoslibrary": "Photos libraries",
        "musiclibrary": "Music libraries",
        "xcarchive": "Xcode archives"
    ]

    /// How many read-only folders one candidate lists.
    public static let readOnlyLimit = 10

    /// Every folder directly in `folder`. `isLive` says whether a provider manages a folder now;
    /// by default that's whether macOS reports it as a cloud item, which reads no file.
    /// `isDataless` says whether an item is an online-only placeholder, from its stat flags.
    public static func inspect(
        folder: String, owner: uid_t = getuid(),
        isLive: (String) -> Bool = Self.isManagedByProvider,
        isDataless: @escaping (String, UInt32) -> Bool = { _, flags in flags & UInt32(SF_DATALESS) != 0 }
    ) -> [CloudStorageCandidate] {
        // Listing a folder whose contents were evicted would download them. Never.
        let previous = getiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD)
        setiopolicy_np(
            IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD, IOPOL_MATERIALIZE_DATALESS_FILES_OFF
        )
        defer {
            if previous >= 0 {
                setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD, previous)
            }
        }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
        return names.sorted().compactMap { name in
            let path = folder + "/" + name
            var info = stat()
            guard lstat(path, &info) == 0, info.st_mode & S_IFMT == S_IFDIR else { return nil }
            if isLive(path) || isDataless(path, info.st_flags) {
                return CloudStorageCandidate(path: path, kind: .liveProvider)
            }
            var walk = Walk(root: path, device: info.st_dev, owner: owner, isDataless: isDataless)
            walk.run()
            return walk.candidate()
        }
    }

    /// Whether macOS reports the folder as an item a cloud provider syncs. Reads no file.
    public static func isManagedByProvider(_ path: String) -> Bool {
        let values = try? URL(filePath: path).resourceValues(forKeys: [.isUbiquitousItemKey])
        return values?.isUbiquitousItem ?? false
    }

    /// What to run so the Trash can move items out of a folder that isn't writable, and how to put
    /// its permissions back exactly as they were. Disk Forecast only describes it.
    public static func remedy(path: String, mode: mode_t, ownedByYou: Bool) -> String {
        let original = String(mode & 0o7777, radix: 8)
        let quoted = "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'"
        guard ownedByYou else {
            return "Another account owns this folder, so leave it as it is, or ask whoever owns it."
        }
        return "Only if you've decided to remove what's in it: give just this folder its owner's write permission "
            + "with chmod u+w \(quoted), move the items to the Trash, then put it back exactly with "
            + "chmod \(original) \(quoted). Don't change the folders around it or the provider's own folders."
    }
}

/// One folder in ~/Library/CloudStorage.
public struct CloudStorageCandidate: Sendable, Equatable {
    public enum Kind: String, Sendable {
        /// A provider manages it now. Not listed into.
        case liveProvider
        /// Holds online-only placeholders, so a provider still has a hand in it.
        case placeholders
        /// Everything in it is stored on this Mac and no provider manages it.
        case localArchive
    }

    public struct ContentType: Sendable, Equatable {
        public var title: String
        public var count: Int
        public var bytes: Int64
    }

    public struct ReadOnlyFolder: Sendable, Equatable {
        public var path: String
        public var mode: mode_t
        public var ownedByYou: Bool

        public var remedy: String {
            CloudStorageInspector.remedy(path: path, mode: mode, ownedByYou: ownedByYou)
        }
    }

    public var path: String
    public var kind: Kind
    /// Stored on this Mac, with clones and hard links inside it counted once. Nil for a live provider.
    public var localBytes: Int64?
    /// Of `localBytes`, what's shared with clones or hard links, possibly outside this folder, so
    /// removing it frees less.
    public var sharedBytes: Int64?
    public var localFiles: Int?
    public var onlineOnlyFiles: Int?
    /// What the online-only files would take if downloaded. None of it is on this Mac.
    public var onlineOnlyBytes: Int64?
    public var newestModified: Date?
    public var types: [ContentType]
    /// Folders inside it, itself included, that can't be written, which stops the Trash.
    public var readOnlyFolders: [ReadOnlyFolder]
    public var readOnlyFolderCount: Int
    public var unreadableFolders: Int

    public init(
        path: String, kind: Kind, localBytes: Int64? = nil, sharedBytes: Int64? = nil, localFiles: Int? = nil,
        onlineOnlyFiles: Int? = nil, onlineOnlyBytes: Int64? = nil, newestModified: Date? = nil,
        types: [ContentType] = [], readOnlyFolders: [ReadOnlyFolder] = [], readOnlyFolderCount: Int = 0,
        unreadableFolders: Int = 0
    ) {
        self.path = path
        self.kind = kind
        self.localBytes = localBytes
        self.sharedBytes = sharedBytes
        self.localFiles = localFiles
        self.onlineOnlyFiles = onlineOnlyFiles
        self.onlineOnlyBytes = onlineOnlyBytes
        self.newestModified = newestModified
        self.types = types
        self.readOnlyFolders = readOnlyFolders
        self.readOnlyFolderCount = readOnlyFolderCount
        self.unreadableFolders = unreadableFolders
    }
}

/// Walks one folder that no provider manages, reading directory listings and stat flags only.
private struct Walk {
    let root: String
    let device: dev_t
    let owner: uid_t
    let isDataless: (String, UInt32) -> Bool
    var localBytes: Int64 = 0
    var sharedBytes: Int64 = 0
    var localFiles = 0
    var onlineOnlyFiles = 0
    var onlineOnlyBytes: Int64 = 0
    var newest: TimeInterval = 0
    var types: [String: CloudStorageCandidate.ContentType] = [:]
    var readOnly: [CloudStorageCandidate.ReadOnlyFolder] = []
    var readOnlyCount = 0
    var unreadable = 0
    var seenLinks: Set<UInt64> = []
    var seenClones: Set<UInt64> = []

    init(root: String, device: dev_t, owner: uid_t, isDataless: @escaping (String, UInt32) -> Bool) {
        self.root = root
        self.device = device
        self.owner = owner
        self.isDataless = isDataless
    }

    mutating func run() {
        var info = stat()
        guard lstat(root, &info) == 0 else { return }
        noteFolder(root, info)
        var queue: [(path: String, type: String?)] = [(root, nil)]
        let reader = BulkReader()
        defer { reader.deallocate() }
        while let (folder, type) = queue.popLast() {
            let descriptor = open(folder, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
            guard descriptor >= 0 else {
                unreadable += 1
                continue
            }
            var entries: [BulkReader.Entry] = []
            reader.read(descriptor) { entries.append($0) }
            close(descriptor)
            for entry in entries {
                let path = folder + "/" + entry.name
                var info = stat()
                guard lstat(path, &info) == 0, info.st_dev == device else { continue }
                newest = max(newest, entry.modified)
                if isDataless(path, info.st_flags) {
                    onlineOnlyFiles += 1
                    onlineOnlyBytes += Int64(info.st_size)
                    continue
                }
                if entry.type == .directory {
                    noteFolder(path, info)
                    let ext = (entry.name as NSString).pathExtension.lowercased()
                    let inner = type ?? (CloudStorageInspector.contentTypes[ext] != nil ? ext : nil)
                    if inner != nil, type == nil, let title = CloudStorageInspector.contentTypes[ext] {
                        types[ext, default: .init(title: title, count: 0, bytes: 0)].count += 1
                    }
                    queue.append((path, inner))
                    continue
                }
                let bytes = counted(entry, path: path)
                localBytes += bytes
                localFiles += 1
                if let type { types[type]?.bytes += bytes }
            }
        }
    }

    /// The bytes a file adds that weren't counted already, noting what it shares.
    private mutating func counted(_ entry: BulkReader.Entry, path: String) -> Int64 {
        let linked = entry.linkCount > 1
        if linked, !seenLinks.insert(entry.fileID).inserted { return 0 }
        guard entry.cloneReferences > 1 else {
            if linked { sharedBytes += entry.allocatedBytes }
            return entry.allocatedBytes
        }
        let unshared = min(entry.allocatedBytes, BulkReader.privateSize(of: path) ?? 0)
        guard seenClones.insert(entry.cloneID).inserted else { return unshared }
        sharedBytes += linked ? entry.allocatedBytes : entry.allocatedBytes - unshared
        return entry.allocatedBytes
    }

    private mutating func noteFolder(_ path: String, _ info: stat) {
        guard info.st_mode & S_IWUSR == 0 || info.st_uid != owner else { return }
        readOnlyCount += 1
        guard readOnly.count < CloudStorageInspector.readOnlyLimit else { return }
        readOnly.append(.init(path: path, mode: info.st_mode, ownedByYou: info.st_uid == owner))
    }

    func candidate() -> CloudStorageCandidate {
        CloudStorageCandidate(
            path: root, kind: onlineOnlyFiles > 0 ? .placeholders : .localArchive, localBytes: localBytes,
            sharedBytes: sharedBytes, localFiles: localFiles, onlineOnlyFiles: onlineOnlyFiles,
            onlineOnlyBytes: onlineOnlyBytes, newestModified: newest > 0 ? Date(timeIntervalSince1970: newest) : nil,
            types: types.values.sorted { $0.bytes > $1.bytes }, readOnlyFolders: readOnly,
            readOnlyFolderCount: readOnlyCount, unreadableFolders: unreadable
        )
    }
}
