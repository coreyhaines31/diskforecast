import Foundation

/// The language models Cotypist downloads into its own Application Support folder, one entry per
/// model file. Only recognized model files are listed: Cotypist's settings, history, and anything
/// else beside them stay out of the list. Which model Cotypist has selected or loaded isn't
/// recorded anywhere Disk Forecast can rely on, so no model is called unused; one a running
/// program has open is held back when moving to the Trash, as everything else is.
extension CleanupCatalog {
    static let cotypistModels = "Library/Application Support/app.cotypist.Cotypist/Models"
    static let modelExtensions: Set<String> = ["gguf"]

    func cotypistModels(_ scan: ScanResult) -> [Candidate] {
        children(of: Self.cotypistModels, in: scan) { $0.hasPrefix(".") }.compactMap { candidate in
            let file = candidate.path as NSString
            var info = stat()
            guard Self.modelExtensions.contains(file.pathExtension.lowercased()),
                  lstat(candidate.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG
            else { return nil }
            return Candidate(
                path: candidate.path,
                detail: Self.sharesStorage(candidate.path, info: info) ? Self.sharedStorageNote : nil,
                name: (file.lastPathComponent as NSString).deletingPathExtension
            )
        }
    }

    static let sharedStorageNote = "Shares its storage with another file, so moving it to the Trash frees less"

    /// Whether a file is a hard link or an APFS clone of another, so removing it frees less than
    /// its size, or nothing.
    static func sharesStorage(_ path: String, info: stat) -> Bool {
        if info.st_nlink > 1 { return true }
        let allocated = Int64(info.st_blocks) * 512
        return BulkReader.privateSize(of: path).map { $0 < allocated } ?? false
    }
}
