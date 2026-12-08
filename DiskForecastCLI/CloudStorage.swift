import DiskForecastCore
import Foundation

/// `diskforecast cloud-storage`: each folder in ~/Library/CloudStorage and what it keeps locally.
func describe(_ storage: CLICloudStorage) -> String {
    var lines = [storage.exclusion, ""]
    if storage.folders.isEmpty { lines.append("Nothing in \(shortened(storage.folder)).") }
    for folder in storage.folders {
        var summary = shortened(folder.path)
        if let bytes = folder.localBytes { summary += " · \(Bytes.format(bytes)) on this Mac" }
        if let online = folder.onlineOnlyFiles, online > 0 { summary += " · \(online) online-only, not downloaded" }
        lines.append(summary)
        lines.append("  \(folder.explanation)")
        if let shared = folder.sharedBytes, shared > 0 {
            lines.append("  \(Bytes.format(shared)) of it is shared with clones or hard links, so removing it "
                + "frees less.")
        }
        for type in folder.types {
            lines.append("  \(Bytes.format(type.bytes).padding(toLength: 8, withPad: " ", startingAt: 0)) "
                + "\(type.title) (\(type.count))")
        }
        for readOnly in folder.readOnlyFolders ?? [] {
            lines.append("  Not writable (\(readOnly.mode)): \(shortened(readOnly.path)). \(readOnly.remedy)")
        }
        if let count = folder.readOnlyFolderCount, count > (folder.readOnlyFolders?.count ?? 0) {
            lines.append("  …and \(count - (folder.readOnlyFolders?.count ?? 0)) more folders that aren't writable.")
        }
        lines.append("")
    }
    lines.append(storage.removal)
    return lines.joined(separator: "\n")
}
