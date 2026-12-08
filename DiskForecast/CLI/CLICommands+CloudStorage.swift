import DiskForecastCore
import Foundation

// `diskforecast cloud-storage`, kept out of the class body so it stays short.
extension CLICommands {
    /// What ~/Library/CloudStorage holds, looked at only when asked. Reads metadata only and changes nothing.
    func cloudStorage() async -> CLIResponse {
        let folder = scan.home + "/Library/CloudStorage"
        let candidates = await Task.detached(priority: .userInitiated) {
            CloudStorageInspector.inspect(folder: folder)
        }.value
        var response = CLIResponse()
        response.cloudStorage = CLICloudStorage(folder: folder, inspectedAt: Date(), candidates: candidates)
        if !FullDiskAccess.isGranted {
            response.notes.append("Full Disk Access is off, so macOS may keep some of these folders closed.")
        }
        return response
    }
}
