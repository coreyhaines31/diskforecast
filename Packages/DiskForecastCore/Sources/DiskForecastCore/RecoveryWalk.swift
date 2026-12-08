import Darwin
import Foundation

/// Reads the files of a selection from disk for a `RecoveryEstimate`. Only attributes are read,
/// never contents, and an iCloud file that isn't downloaded stays that way. Links aren't followed,
/// and other volumes mounted inside aren't entered. Blocks, so call it off the main thread.
public enum RecoveryWalk {
    /// The estimate for deleting `paths` together. A path inside another counts once, with it.
    /// `snapshots` are the dates of local snapshots. Stops at `deadline`, or once `isCancelled`
    /// says so, and then says it's incomplete.
    public static func estimate(
        _ paths: [String], snapshots: [Date] = [], deadline: Date = .distantFuture,
        isCancelled: () -> Bool = { false }
    ) -> RecoveryEstimate {
        let policyType = IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES
        let previous = getiopolicy_np(policyType, IOPOL_SCOPE_THREAD)
        setiopolicy_np(policyType, IOPOL_SCOPE_THREAD, IOPOL_MATERIALIZE_DATALESS_FILES_OFF)
        defer { if previous >= 0 { setiopolicy_np(policyType, IOPOL_SCOPE_THREAD, previous) } }
        let reader = BulkReader()
        defer { reader.deallocate() }
        var tally = RecoveryTally(snapshots: snapshots)
        let dated = !snapshots.isEmpty
        var folders: [(path: String, device: Int32)] = []
        for path in RecoveryEstimate.outermost(paths) {
            var info = stat()
            guard lstat(path, &info) == 0 else {
                tally.unreadable(path)
                continue
            }
            if info.st_mode & S_IFMT == S_IFDIR {
                folders.append((path, info.st_dev))
            } else if let file = single(path, reader: reader, dated: dated) {
                tally.add(file)
            } else {
                tally.unreadable(path)
            }
        }
        while let folder = folders.popLast() {
            if isCancelled() || Date() > deadline {
                tally.stopped()
                break
            }
            let descriptor = open(folder.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
            guard descriptor >= 0 else {
                tally.unreadable(folder.path)
                continue
            }
            reader.read(descriptor) { entry in
                let path = folder.path + "/" + entry.name
                if entry.type == .directory {
                    if entry.device == folder.device { folders.append((path, folder.device)) }
                } else {
                    tally.add(file(entry, path: path, dated: dated))
                }
            }
            close(descriptor)
        }
        return tally.finish()
    }

    /// A selected file on its own, read from its folder's listing so it gets the same attributes.
    private static func single(_ path: String, reader: BulkReader, dated: Bool) -> RecoveryEstimate.File? {
        let folder = (path as NSString).deletingLastPathComponent
        let name = (path as NSString).lastPathComponent
        let descriptor = open(folder, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard descriptor >= 0 else { return nil }
        defer { close(descriptor) }
        var found: RecoveryEstimate.File?
        reader.read(descriptor) { entry in
            if entry.name == name, entry.type != .directory { found = file(entry, path: path, dated: dated) }
        }
        return found
    }

    private static func file(_ entry: BulkReader.Entry, path: String, dated: Bool) -> RecoveryEstimate.File {
        var created: Date?
        if dated {
            var info = stat()
            if lstat(path, &info) == 0 {
                let time = info.st_birthtimespec
                created = Date(timeIntervalSince1970: TimeInterval(time.tv_sec) + TimeInterval(time.tv_nsec) / 1e9)
            }
        }
        return RecoveryEstimate.File(
            path: path, fileID: entry.fileID, linkCount: entry.linkCount, allocatedBytes: entry.allocatedBytes,
            cloneID: entry.cloneID, cloneReferences: entry.cloneReferences,
            privateBytes: entry.cloneReferences > 1 ? BulkReader.privateSize(of: path) : nil, created: created
        )
    }
}

extension LocalSnapshots {
    /// When each local snapshot was taken, from names like 2026-10-05-101530, in local time.
    public static func dates(_ names: [String], timeZone: TimeZone = .current) -> [Date] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return names.compactMap(formatter.date(from:))
    }

    /// The local snapshots of the startup disk now, from `tmutil listlocalsnapshots /`. Nil when
    /// they couldn't be listed. Blocks for up to 10 seconds.
    public static func current() -> [Date]? {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/tmutil")
        process.arguments = ["listlocalsnapshots", "/"]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard let result = try? TimedProcess.run(process, output: output, timeout: 10), result.succeeded else {
            return nil
        }
        return dates(parse(String(bytes: result.data, encoding: .utf8) ?? ""))
    }
}
