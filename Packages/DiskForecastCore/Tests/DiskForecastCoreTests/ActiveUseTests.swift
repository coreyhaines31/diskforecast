@testable import DiskForecastCore
import Foundation
import Testing

struct ActiveUseTests {
    let home: String

    init() throws {
        let base = TestFolders.make("DiskForecastActiveUse")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        home = Trasher.resolved(base.path)
    }

    private func write(_ relativePath: String, bytes: Int = 4_096) throws {
        let url = URL(filePath: home + "/" + relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(count: bytes).write(to: url)
    }

    private var npx: String { home + "/.npm/_npx" }

    @Test func offersTheNpxPackagesNoServerRunsFrom() throws {
        try write(".npm/_npx/4f2a/node_modules/slack-mcp-server/index.js")
        try write(".npm/_npx/9b1c/node_modules/old-tool/index.js")
        try write(".npm/_npx/e0d3/node_modules/other/index.js")
        let entry = CleanupEntry(path: npx, bytes: 300)
        let server = npx + "/4f2a/node_modules/slack-mcp-server/index.js"
        let openFiles = OpenFiles(programs: [
            OpenFiles.Program(name: "node", paths: ["/opt/homebrew/bin/node", server], pid: 42)
        ])
        let sizes = [npx + "/4f2a": Int64(100), npx + "/9b1c": 120, npx + "/e0d3": 80]

        let use = ActiveUse.check([entry], openFiles: openFiles, home: home) { sizes[$0] }
        #expect(use.blocked.map(\.path) == [npx + "/4f2a"])
        #expect(use.blocked.first?.programs.map(\.pid) == [42])
        #expect(use.blocked.first?.within == npx)
        #expect(use.blockedBytes == 100)
        #expect(use.eligible.map(\.path) == [npx + "/9b1c", npx + "/e0d3"])
        #expect(use.eligibleBytes == 200)
        #expect(use.inactiveEntries(of: [entry]).map(\.path) == [npx + "/9b1c", npx + "/e0d3"])

        var listed = CLICleanupEntry(path: npx, bytes: 300)
        listed.note(use)
        #expect(listed.blocked?.map(\.path) == [npx + "/4f2a"])
        #expect(listed.blocked?.first?.usedBy == [CLIActiveProgram(name: "node", pid: 42)])
        #expect(listed.eligibleBytes == 200)
    }

    @Test func reportsBlockedAndEligibleBytesInJSON() throws {
        let use = ActiveUse(
            eligible: [ActiveUse.Part(path: npx + "/9b1c", bytes: 120, within: npx)],
            blocked: [ActiveUse.Blocked(
                path: npx + "/4f2a", bytes: 100, within: npx,
                programs: [OpenFiles.Program(name: "node", paths: [], pid: 42)]
            )]
        )
        let report = CLITrashReport(confirmed: false, paths: [npx], bytes: 220, use: use)
        let json = try String(bytes: CLIProtocol.encoder().encode(report), encoding: .utf8) ?? ""
        #expect(json.contains(#""blockedBytes":100"#) && json.contains(#""eligibleBytes":120"#))
        #expect(json.contains(#""usedBy":[{"name":"node","pid":42}]"#))
        #expect(try CLIProtocol.decoder().decode(CLITrashReport.self, from: Data(json.utf8)) == report)
        // Without a check, the report reads exactly as it did before these fields.
        let plain = try CLIProtocol.encoder().encode(CLITrashReport(confirmed: true, paths: [], bytes: 0))
        #expect(String(bytes: plain, encoding: .utf8) == #"{"bytes":0,"confirmed":true,"failed":[],"paths":[]}"#)
    }

    @Test func aFolderInUseThatIsNotSeparateDownloadsIsBlockedWhole() throws {
        try write("Library/Caches/com.example.app/a/blob")
        try write("Library/Caches/com.example.app/b/blob")
        let busy = CleanupEntry(path: home + "/Library/Caches/com.example.app", bytes: 50, name: "Example")
        let idle = CleanupEntry(path: home + "/Library/Caches/com.example.idle", bytes: 30)
        let openFiles = OpenFiles(processes: [(name: "Example", paths: [busy.path + "/a/blob"])])

        let use = ActiveUse.check([busy, idle], openFiles: openFiles, home: home)
        #expect(use.blocked.map(\.path) == [busy.path])
        #expect(use.blocked.first?.within == nil)
        #expect(use.eligible == [ActiveUse.Part(path: idle.path, bytes: 30, within: nil)])
        // A listed entry keeps its own checks and name when it goes whole.
        #expect(use.inactiveEntries(of: [busy, idle]) == [idle])

        var untouched = CLICleanupEntry(path: idle.path, bytes: 30)
        untouched.note(use)
        #expect(untouched.blocked == nil && untouched.eligibleBytes == nil)
    }

    @Test func aProgramRunningFromTheNpxFolderItselfBlocksAllOfIt() throws {
        try write(".npm/_npx/4f2a/index.js")
        let openFiles = OpenFiles(processes: [(name: "npm", paths: [npx])])
        let use = ActiveUse.check([CleanupEntry(path: npx, bytes: 10)], openFiles: openFiles, home: home)
        #expect(use.blocked.map(\.path) == [npx])
        #expect(use.eligible.isEmpty)
    }

    @Test func readsTheArgumentsOfAProcess() {
        var buffer: [UInt8] = withUnsafeBytes(of: Int32(3).littleEndian) { Array($0) }
        buffer += Array("/opt/homebrew/bin/node".utf8) + [0, 0, 0]
        for argument in ["node", "/Users/me/.npm/_npx/4f2a/index.js", "--stdio", "HOME=/Users/me"] {
            buffer += Array(argument.utf8) + [0]
        }
        #expect(OpenFiles.arguments(inProcArgs: buffer) == ["node", "/Users/me/.npm/_npx/4f2a/index.js", "--stdio"])
        #expect(OpenFiles.arguments(inProcArgs: [1, 0]).isEmpty)
    }

    /// Regression: an MCP server started by npx runs as `node ~/.npm/_npx/<hash>/…/index.js` and
    /// has nothing open there, so only its arguments show it's using that package.
    @Test func findsAServerRunningFromAChildOfNpx() throws {
        try write(".npm/_npx/4f2a/node_modules/slack-mcp-server/index.js")
        try write(".npm/_npx/9b1c/node_modules/old-tool/index.js")
        let script = npx + "/4f2a/node_modules/slack-mcp-server/index.js"
        let server = Process()
        server.executableURL = URL(filePath: "/bin/sh")
        // The script path is only an argument, as node's is. The second command keeps sh from
        // replacing itself with sleep.
        server.arguments = ["-c", "sleep 30; :", "slack-mcp-server", script]
        try server.run()
        defer { server.terminate() }
        Thread.sleep(forTimeInterval: 0.3)

        let use = ActiveUse.check([CleanupEntry(path: npx, bytes: 8_192)], openFiles: .current(), home: home)
        #expect(use.blocked.map(\.path) == [npx + "/4f2a"])
        #expect(use.blocked.first?.programs.contains { $0.pid == server.processIdentifier } == true)
        #expect(use.eligible.map(\.path) == [npx + "/9b1c"])
        #expect(use.eligibleBytes > 0)

        // Trashing only what's free moves the idle package and leaves the server's.
        let report = TestFolders.trasher(home: home).trash(use.inactiveEntries(of: [CleanupEntry(path: npx, bytes: 0)]))
        #expect(report.moved == [npx + "/9b1c"])
        #expect(FileManager.default.fileExists(atPath: script))
    }
}
