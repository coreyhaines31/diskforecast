import AppKit
import QuickLookThumbnailing
import SwiftUI

/// A small Quick Look preview of a screenshot or screen recording on the cleanup list, so it can
/// be recognized without opening it. Made only when its row is shown, by macOS's own thumbnailer,
/// and never for a file that's only in iCloud, which the list doesn't include.
struct CaptureThumbnail: View {
    let path: String
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: "photo").foregroundStyle(.tertiary)
            }
        }
        .frame(width: 40, height: 28)
        .task(id: path) {
            let scale = NSScreen.main?.backingScaleFactor ?? 2
            let request = QLThumbnailGenerator.Request(
                fileAt: URL(filePath: path), size: CGSize(width: 40, height: 28), scale: scale,
                representationTypes: .thumbnail
            )
            image = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
        }
    }
}
