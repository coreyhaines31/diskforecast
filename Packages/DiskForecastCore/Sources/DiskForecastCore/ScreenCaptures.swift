import Foundation

/// Screenshots and screen recordings that still have the name macOS, iOS, or a capture app gave
/// them, like "Screenshot 2026-12-07 at 10.00.00.png". The name only says how a file was made, not
/// whether anyone still needs it, so these are only ever offered as Worth a look, unchecked, and a
/// name that doesn't match exactly (a renamed file, a camera clip like IMG_1234.MOV) isn't listed.
public enum ScreenCapture {
    public enum Kind: Sendable, Equatable {
        case screenshot, recording
    }

    /// The cleanup items these are listed under.
    public static let recordingsItem = "default-screen-recordings"
    public static let screenshotsItem = "default-screenshots"
    public static let filedItem = "filed-screen-captures"
    public static let items: Set<String> = [recordingsItem, screenshotsItem, filedItem]

    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "tif", "tiff", "gif", "webp"]
    static let videoExtensions: Set<String> = ["mov", "mp4", "m4v", "webm"]

    private struct Pattern {
        let expression: NSRegularExpression
        let kinds: Set<Kind>

        init(_ pattern: String, _ kinds: Set<Kind>) {
            // swiftlint:disable:next force_try
            expression = try! NSRegularExpression(pattern: "^" + pattern + "$")
            self.kinds = kinds
        }
    }

    /// "2026-12-07 at 10.00.00", with " PM" in 12-hour regions, where macOS puts a narrow
    /// no-break space before it.
    private static let stamp = #"\d{4}-\d{2}-\d{2} at \d{1,2}\.\d{2}\.\d{2}(?:[ \x{202F}][AP]M)?"#
    /// What macOS adds when two captures land in the same second.
    private static let repeated = #"(?: \(\d+\)| \d+)?"#

    private static let patterns: [Pattern] = [
        // macOS's Screenshot app and QuickTime, before and after macOS Mojave renamed Screen Shot.
        Pattern("(?:Screenshot|Screen Shot) " + stamp + repeated, [.screenshot]),
        Pattern("Screen Recording " + stamp + repeated, [.recording]),
        // iOS screen recordings, as they arrive by AirDrop or Image Capture.
        Pattern(#"ScreenRecording_\d{2}-\d{2}-\d{4}[ _]\d{2}-\d{2}-\d{2}(?:_\d+)?"#, [.recording]),
        Pattern(#"RPReplay_Final\d{9,}"#, [.recording]),
        // Capture apps' own defaults: CleanShot X, Kap, Shottr, and Android's screenshots.
        Pattern("CleanShot " + stamp + "(?:@2x)?" + repeated, [.screenshot, .recording]),
        Pattern("Kapture " + stamp + repeated, [.recording]),
        Pattern(#"SCR-\d{8}-[a-z0-9]{3,5}"#, [.screenshot]),
        Pattern(#"Screenshot_\d{8}[-_]\d{6}"#, [.screenshot])
    ]

    /// Whether a file name is a screenshot's or a screen recording's default name, and which. The
    /// extension has to fit too: a ".png" named like a screen recording isn't one.
    public static func kind(ofFileNamed name: String) -> Kind? {
        let file = name as NSString
        let fileExtension = file.pathExtension.lowercased()
        let kind: Kind
        if imageExtensions.contains(fileExtension) {
            kind = .screenshot
        } else if videoExtensions.contains(fileExtension) {
            kind = .recording
        } else {
            return nil
        }
        let stem = file.deletingPathExtension
        let range = NSRange(stem.startIndex..., in: stem)
        let matches = patterns.contains {
            $0.kinds.contains(kind) && $0.expression.firstMatch(in: stem, range: range) != nil
        }
        return matches ? kind : nil
    }

    /// One capture found on disk.
    struct Found: Sendable {
        let path: String
        let kind: Kind
        /// Kept in a folder the person made, rather than where captures land by default.
        let filed: Bool
        /// The folder it's in, from the home folder, like "Documents/Client/Reference".
        let folder: String
        /// When it was made or last changed, whichever is earlier.
        let date: Date
        /// What it takes up on disk.
        let allocated: Int64
        /// What moving it to the Trash and emptying the Trash would free: less than `allocated`
        /// when it shares its storage with a clone, nothing while another hard link keeps it.
        let freed: Int64
        let sharesStorage: Bool
    }
}

/// Finding them, and the three items they're listed under.
extension CleanupCatalog {
    /// Where captures land by default, and where people move them.
    static let screenCaptureFolders = ["Desktop", "Documents", "Downloads", "Movies", "Pictures"]
    /// Folders named like a place captures land by default, which aren't counted as the person's
    /// own filing.
    static let captureFolderNames: Set<String> = [
        "screenshots", "screen shots", "screenshot", "screen recordings", "screen captures", "screencaptures",
        "cleanshot", "kap"
    ]
    /// How far below Desktop, Documents, and the rest to look.
    static let screenCaptureDepth = 5
    /// Captures younger than this are probably still in use.
    static let minimumCaptureAge: TimeInterval = 7 * 86_400
    /// Screenshots are small; they're only worth a row once they add up to this.
    static let minimumScreenshotsBytes: Int64 = 20_000_000

    /// Every default-named capture old enough to list, in the folders the scan reached. Nothing in
    /// a git repository, a build folder, an app's package (like a Photos library), or a hidden
    /// folder is looked at, and a file that's only in iCloud isn't touched or listed, since
    /// removing it frees nothing.
    func findScreenCaptures(in scan: ScanResult) -> [ScreenCapture.Found] {
        let tree = scan.tree
        let cutoff = now.addingTimeInterval(-Self.minimumCaptureAge)
        let buildFolders = Set(scan.artifacts.map(\.node))
        var found: [ScreenCapture.Found] = []
        for root in Self.screenCaptureFolders {
            guard let top = tree.node(at: path(root)) else { continue }
            var stack = [(node: top, depth: 0, filed: false)]
            while let (folder, depth, filed) = stack.popLast() {
                let folderPath = tree.path(of: folder)
                // A project's own files, like screenshots in its docs, aren't captures to review.
                guard Self.isMissing(folderPath + "/.git") else { continue }
                let names = (try? FileManager.default.contentsOfDirectory(atPath: folderPath)) ?? []
                for name in names where !name.hasPrefix(".") {
                    guard let kind = ScreenCapture.kind(ofFileNamed: name),
                          let capture = Self.capture(
                            folderPath + "/" + name, kind: kind, filed: filed,
                            folder: String(folderPath.dropFirst(home.count + 1))
                          ),
                          capture.date <= cutoff
                    else { continue }
                    found.append(capture)
                }
                guard depth < Self.screenCaptureDepth else { continue }
                for child in tree.children[folder].map(Int.init) {
                    let name = tree.names[child]
                    // Hidden folders, and packages like Photos Library.photoslibrary, aren't the person's filing.
                    guard !name.hasPrefix("."), (name as NSString).pathExtension.isEmpty,
                          !buildFolders.contains(child)
                    else { continue }
                    let ownFolder = !Self.captureFolderNames.contains(name.lowercased())
                    stack.append((child, depth + 1, filed || ownFolder))
                }
            }
        }
        return found
    }

    private static func capture(
        _ path: String, kind: ScreenCapture.Kind, filed: Bool, folder: String
    ) -> ScreenCapture.Found? {
        var info = stat()
        guard lstat(path, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
              info.st_flags & UInt32(SF_DATALESS) == 0
        else { return nil }
        let allocated = Int64(info.st_blocks) * 512
        guard allocated > 0 else { return nil }
        let created = Date(timeIntervalSince1970: TimeInterval(info.st_birthtimespec.tv_sec))
        let modified = Date(timeIntervalSince1970: TimeInterval(info.st_mtimespec.tv_sec))
        let freed: Int64
        if info.st_nlink > 1 {
            freed = 0
        } else {
            freed = min(allocated, BulkReader.privateSize(of: path) ?? allocated)
        }
        return ScreenCapture.Found(
            path: path, kind: kind, filed: filed, folder: folder, date: min(created, modified),
            allocated: allocated, freed: freed, sharesStorage: freed < allocated
        )
    }

    /// Default-named recordings where captures land: each one big enough to list.
    func screenRecordings(_ scan: ScanResult) -> [Candidate] {
        screenCaptures.filter { !$0.filed && $0.kind == .recording && $0.allocated >= Self.minimumEntryBytes }
            .map(captureCandidate)
    }

    /// Default-named screenshots where captures land, once there are enough of them to matter.
    func screenshots(_ scan: ScanResult) -> [Candidate] {
        Self.enough(screenCaptures.filter { !$0.filed && $0.kind == .screenshot }).map(captureCandidate)
    }

    /// Default-named captures the person moved into a folder of their own, like a project's
    /// reference folder: listed apart, so they're never mixed in with ones left on the Desktop.
    func filedScreenCaptures(_ scan: ScanResult) -> [Candidate] {
        Self.enough(screenCaptures.filter(\.filed)).map(captureCandidate)
    }

    private static func enough(_ captures: [ScreenCapture.Found]) -> [ScreenCapture.Found] {
        captures.reduce(0) { $0 + $1.allocated } >= minimumScreenshotsBytes ? captures : []
    }

    private func captureCandidate(_ capture: ScreenCapture.Found) -> Candidate {
        let made = capture.kind == .screenshot ? "Taken" : "Recorded"
        var detail = "\(made) \(Age.phrase(from: capture.date, to: now)) · "
            + (capture.filed ? "kept in \(capture.folder)" : "in \(capture.folder)")
        if capture.sharesStorage { detail += " · " + Self.sharedStorageNote }
        return Candidate(path: capture.path, detail: detail, bytes: capture.freed, date: capture.date)
    }
}
