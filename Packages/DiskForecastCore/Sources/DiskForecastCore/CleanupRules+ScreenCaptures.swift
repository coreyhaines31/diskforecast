import Foundation

// Screen-capture rules, kept out of CleanupRules.swift so it stays within the lint limits.
extension CleanupCatalog {
    /// Default-named screenshots and screen recordings, listed just before big downloads so the
    /// downloads rule never claims them.
    var screenCaptureRules: [CleanupRule] {
        [
            CleanupRule(
                id: ScreenCapture.recordingsItem, title: "Screen recordings with their original names",
                explanation: "Screen recordings still named the way macOS, iOS, or a capture app named them, like "
                    + "Screen Recording 2026-12-07 at 10.00.00, on the Desktop or in Documents, Downloads, Movies, "
                    + "or Pictures, and older than a week. The name only says how each was made, not whether you "
                    + "still need it, so play one before removing it. Camera videos like IMG_1234.MOV and "
                    + "recordings you renamed aren't listed.",
                group: .worthALook, minimumBytes: 0
            ) { catalog, scan in catalog.screenRecordings(scan) },
            CleanupRule(
                id: ScreenCapture.screenshotsItem, title: "Screenshots with their original names",
                explanation: "Screenshots still named the way macOS or a capture app named them, like Screenshot "
                    + "2026-12-07 at 10.00.00, on the Desktop or in Documents, Downloads, Movies, or Pictures, and "
                    + "older than a week. Each is small, so they're only listed once they add up to 20 MB. The "
                    + "name doesn't say whether you still need one, so look before removing it.",
                group: .worthALook, minimumBytes: 0
            ) { catalog, scan in catalog.screenshots(scan) },
            CleanupRule(
                id: ScreenCapture.filedItem, title: "Screenshots and recordings in your own folders",
                explanation: "Default-named screenshots and screen recordings you've moved into a folder of your "
                    + "own, which may be reference material for a project. They're listed apart from ones left "
                    + "where captures land, and each says which folder it's in. Nothing in a git repository or "
                    + "an app's library is listed.",
                group: .worthALook, minimumBytes: 0
            ) { catalog, scan in catalog.filedScreenCaptures(scan) }
        ]
    }
}
