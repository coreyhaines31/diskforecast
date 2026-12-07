import Foundation

/// Calls back when anything is added to, removed from, or renamed at the top of the Trash folder,
/// whoever does it: Finder, the trash command, or another app. Stops on its own when the folder
/// itself is removed or replaced; make a new one then.
public final class TrashWatcher: @unchecked Sendable {
    private let source: DispatchSourceFileSystemObject

    /// Nil when the folder can't be opened, as without Full Disk Access.
    public init?(folder: String, onChange: @escaping @Sendable () -> Void) {
        let descriptor = open(folder, O_EVTONLY)
        guard descriptor >= 0 else { return nil }
        source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor, eventMask: [.write, .link, .rename, .delete, .revoke],
            queue: .global(qos: .utility)
        )
        let source = source
        source.setEventHandler {
            if !source.data.isDisjoint(with: [.rename, .delete, .revoke]) { source.cancel() }
            onChange()
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
    }

    public var isCancelled: Bool { source.isCancelled }

    deinit {
        source.cancel()
    }
}
