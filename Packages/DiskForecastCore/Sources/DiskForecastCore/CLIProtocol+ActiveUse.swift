import Foundation

extension CLITrashReport {
    public init(
        confirmed: Bool, paths: [String], bytes: Int64, failed: [CLITrashFailure] = [], use: ActiveUse,
        inactiveOnly: Bool? = nil
    ) {
        self.init(confirmed: confirmed, paths: paths, bytes: bytes, failed: failed)
        self.inactiveOnly = inactiveOnly
        eligible = use.eligible.map { CLIEligiblePath(path: $0.path, bytes: $0.bytes, within: $0.within) }
        eligibleBytes = use.eligibleBytes
        blocked = use.blocked.map(CLIBlockedPath.init)
        blockedBytes = use.blockedBytes
    }
}

extension CLICleanupEntry {
    /// Fills in `blocked` and `eligibleBytes` for an entry a running program is using.
    public mutating func note(_ use: ActiveUse) {
        let blocked = use.blocked.filter { $0.path == path || $0.within == path }
        guard !blocked.isEmpty else { return }
        self.blocked = blocked.map(CLIBlockedPath.init)
        eligibleBytes = use.eligible.filter { $0.path == path || $0.within == path }.reduce(0) { $0 + $1.bytes }
    }
}

/// Something a running program is using, so it stays where it is. Quitting the program frees it;
/// Disk Forecast never stops a program itself.
public struct CLIBlockedPath: Codable, Equatable, Sendable {
    public var path: String
    public var bytes: Int64
    /// The cleanup entry it's in, when it's only part of one.
    public var within: String?
    public var usedBy: [CLIActiveProgram]

    public init(path: String, bytes: Int64, within: String? = nil, usedBy: [CLIActiveProgram]) {
        self.path = path
        self.bytes = bytes
        self.within = within
        self.usedBy = usedBy
    }

    public init(_ blocked: ActiveUse.Blocked) {
        self.init(
            path: blocked.path, bytes: blocked.bytes, within: blocked.within,
            usedBy: blocked.programs.map { CLIActiveProgram(name: $0.name, pid: Int($0.pid), app: $0.app) }
        )
    }
}

public struct CLIActiveProgram: Codable, Equatable, Sendable {
    /// The app, or the process name for a command like node.
    public var name: String
    public var pid: Int
    /// The terminal app a Claude Code session runs in.
    public var app: String?

    public init(name: String, pid: Int, app: String? = nil) {
        self.name = name
        self.pid = pid
        self.app = app
    }
}

/// Something that can go to the Trash without quitting anything.
public struct CLIEligiblePath: Codable, Equatable, Sendable {
    public var path: String
    public var bytes: Int64
    /// The cleanup entry it's in, when it's only part of one.
    public var within: String?

    public init(path: String, bytes: Int64, within: String? = nil) {
        self.path = path
        self.bytes = bytes
        self.within = within
    }
}

/// A part picked inside a build folder on the cleanup list, like `.next/server`.
public struct CLISelection: Codable, Equatable, Sendable {
    public var path: String
    /// What the picked part holds.
    public var bytes: Int64
    /// The listed build folder it's in, and what all of that folder holds.
    public var within: String
    public var withinBytes: Int64

    public init(_ selection: BuildSelection) {
        path = selection.path
        bytes = selection.bytes
        within = selection.root.path
        withinBytes = selection.root.bytes
    }
}
