@testable import DiskForecastCore
import Foundation

/// Where tests make their folders: one folder per test run, removed when the run ends. Tests used
/// to make theirs straight in the temporary folder and leave them there, which added up to
/// thousands of folders and several gigabytes.
enum TestFolders {
    static let root: URL = {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "DiskForecastTests-\(ProcessInfo.processInfo.processIdentifier)")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        atexit { try? FileManager.default.removeItem(at: TestFolders.root) }
        return url
    }()

    /// A path for a new folder or file that nothing else in this run uses. Not created.
    static func make(_ name: String) -> URL {
        root.appending(path: "\(name)-\(UUID().uuidString)")
    }

    /// Moves test fixtures within this run's folder instead of into the user's real Trash.
    static func trasher(
        home: String, agentScratch: String = AgentScratch.folder, userTemp: String = UserTemp.folder
    ) -> Trasher {
        Trasher(home: home, agentScratch: agentScratch, userTemp: userTemp) { source in
            let destination = make("Trash").appending(path: source.lastPathComponent)
            try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: source, to: destination)
            return destination
        }
    }
}
