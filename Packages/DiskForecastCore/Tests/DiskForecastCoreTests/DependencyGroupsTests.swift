@testable import DiskForecastCore
import Foundation
import Testing

struct DependencyGroupsTests {
    let now = Date()

    private func write(_ path: String, bytes: Int) throws {
        let url = URL(filePath: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 3, count: bytes).write(to: url)
    }

    /// A Node project's install in `checkout`.
    private func install(in checkout: String, bytes: Int = 400_000) throws {
        try write(checkout + "/package.json", bytes: 10)
        try write(checkout + "/node_modules/pkg/index.js", bytes: bytes)
    }

    private func grouping() -> DependencyGrouping {
        DependencyGrouping(activity: { _ in [:] }, hold: { _, _ in nil })
    }

    private func groups(
        _ base: URL, openFiles: OpenFiles = OpenFiles(programs: [])
    ) async -> (DependencyGroups, ScanResult) {
        let scan = await DiskScanner(options: .init(root: base)).scan()
        return (grouping().groups(scan, openFiles: openFiles), scan)
    }

    @Test func worktreesAndACopiedWorkspaceOfOneRepositoryGroupTogether() async throws {
        let fixture = try GitFixture()
        // A migration workspace somewhere else, cloned from the same repository and renamed, so
        // its name says nothing about which repository it is.
        let migration = fixture.base.path + "/tmp/migration"
        try FileManager.default.createDirectory(atPath: migration, withIntermediateDirectories: true)
        try fixture.git(["clone", "-q", fixture.main, migration + "/scratch"], in: fixture.base.path)
        // A different repository whose folder name starts like the first one's.
        let lookalike = fixture.base.path + "/repo-other"
        try fixture.git(["init", "-q", lookalike], in: fixture.base.path)
        try fixture.commit(in: lookalike)
        for checkout in [fixture.main, fixture.worktree, migration + "/scratch", lookalike] {
            try install(in: checkout)
        }

        let (groups, scan) = await groups(fixture.base)
        #expect(groups.repositories.count == 2)
        let repository = try #require(groups.repositories.first { $0.checkouts.count == 3 })
        #expect(repository.name == "repo")
        let kinds = Dictionary(uniqueKeysWithValues: repository.checkouts.map { ($0.path, $0.kind) })
        #expect(kinds[fixture.main] == .primary)
        #expect(kinds[fixture.worktree] == .worktree)
        #expect(kinds[migration + "/scratch"] == .copy)
        #expect(repository.checkouts.first { $0.kind == .copy }?.workspace == migration)
        let each = scan.allocatedSize(of: fixture.main + "/node_modules") ?? 0
        #expect(repository.bytes == 3 * each)
        #expect(repository.repeatedBytes == 2 * each)
        let other = try #require(groups.repositories.first { $0.checkouts.count == 1 })
        #expect(other.checkouts.first?.path == lookalike)
        #expect(other.key != repository.key)
    }

    @Test func sharedPnpmFilesCountOnceAndNestedFoldersArentAddedAgain() async throws {
        let base = URL(filePath: Trasher.resolved(TestFolders.make("Pnpm").path))
        let store = base.path + "/store/file"
        try write(store, bytes: 500_000)
        for project in ["a", "b"] {
            try write(base.path + "/\(project)/package.json", bytes: 10)
            try FileManager.default.createDirectory(
                atPath: base.path + "/\(project)/node_modules/.pnpm", withIntermediateDirectories: true
            )
            try FileManager.default.linkItem(atPath: store, toPath: base.path + "/\(project)/node_modules/.pnpm/file")
            // A nested project with its own install inside the dependency folder.
            try write(base.path + "/\(project)/node_modules/dep/package.json", bytes: 10)
            try write(base.path + "/\(project)/node_modules/dep/node_modules/x/index.js", bytes: 100_000)
        }
        let (groups, scan) = await groups(base)
        let total = groups.repositories.reduce(0) { $0 + $1.bytes }
        // Exactly what the scan attributes to the two installs: the shared file once, nested installs once.
        let expected = ["a", "b"]
            .compactMap { scan.allocatedSize(of: base.path + "/\($0)/node_modules") }.reduce(0, +)
        #expect(total == expected)
        #expect(groups.repositories.flatMap(\.checkouts).flatMap(\.folders).count == 2)
        #expect(groups.repositories.allSatisfy { $0.checkouts.allSatisfy { $0.kind == .unversioned } })
    }

    @Test func activeToolsAndLocalWorkAreReportedAndOnlyFoldersAreSelectable() async throws {
        let fixture = try GitFixture()
        try install(in: fixture.main)
        try install(in: fixture.worktree)
        // Work that exists only in the worktree.
        try Data("draft".utf8).write(to: URL(filePath: fixture.worktree + "/draft.md"))
        // A running program reports the real path, with /var resolved to /private/var.
        let server = OpenFiles.Program(
            name: "node", paths: [Trasher.resolved(fixture.main) + "/node_modules/pkg/index.js"], pid: 7
        )
        let (groups, scan) = await groups(fixture.base, openFiles: OpenFiles(programs: [server]))
        let repository = try #require(groups.repositories.first)
        let main = try #require(repository.checkouts.first { $0.path == fixture.main })
        let worktree = try #require(repository.checkouts.first { $0.path == fixture.worktree })
        #expect(main.folders.first?.usedBy == ["node"])
        #expect(worktree.localWork?.contains("changed") == true)

        let listed = [
            fixture.main + "/node_modules": "active-builds:aaa",
            fixture.worktree + "/node_modules": "active-builds:bbb"
        ]
        let report = try CLIRepositoryReport(
            groups, query: CLICleanupQuery(byRepository: true), home: fixture.base.path, snapshot: "s",
            listed: listed, now: now
        )
        let checkouts = try #require(report.groups.first?.checkouts)
        let reportedMain = try #require(checkouts.first { $0.path == fixture.main })
        #expect(reportedMain.activity == "inUse")
        #expect(reportedMain.activeTools == ["node"])
        #expect(reportedMain.folders.first?.selectable == false)
        let reportedWorktree = try #require(checkouts.first { $0.path == fixture.worktree })
        // Its install can go; the checkout with the draft in it is never offered.
        #expect(reportedWorktree.folders.map(\.path) == [fixture.worktree + "/node_modules"])
        #expect(reportedWorktree.folders.first?.selectable == true)
        #expect(reportedWorktree.localWork != nil)
        #expect(reportedWorktree.activity == "recentButUnused")
        #expect(reportedWorktree.activityConfidence == "low")
        #expect(reportedWorktree.installBytes == scan.allocatedSize(of: fixture.worktree + "/node_modules"))
    }

    @Test func theReportPagesByRepositoryAndFiltersByPath() throws {
        func checkout(_ path: String, bytes: Int64) -> DependencyGroups.Checkout {
            DependencyGroups.Checkout(
                path: path, kind: .primary, workspace: (path as NSString).deletingLastPathComponent,
                folders: [.init(path: path + "/node_modules", kind: .nodeModules, bytes: bytes, held: nil, usedBy: [])],
                lastWorkedIn: now, lastChanged: now, localWork: nil
            )
        }
        let groups = DependencyGroups(repositories: (1...3).map { index in
            DependencyGroups.Repository(
                key: "root:\(index)", name: "r\(index)",
                checkouts: [checkout("/h/code/r\(index)", bytes: Int64(index) * 1_000)]
            )
        })
        let first = try CLIRepositoryReport(
            groups, query: CLICleanupQuery(limit: 2, byRepository: true), home: "/h", snapshot: "s", listed: [:]
        )
        #expect(first.groups.map(\.name) == ["r3", "r2"])
        #expect(first.repositories == 3)
        #expect(first.bytes == 6_000)
        #expect(first.omitted == 1)
        let second = try CLIRepositoryReport(
            groups, query: CLICleanupQuery(limit: 2, cursor: try #require(first.nextCursor), byRepository: true),
            home: "/h", snapshot: "s", listed: [:]
        )
        #expect(second.groups.map(\.name) == ["r1"])
        #expect(second.nextCursor == nil)
        #expect(throws: CLIUsageError.self) {
            try CLIRepositoryReport(
                groups, query: CLICleanupQuery(cursor: "other:1"), home: "/h", snapshot: "s", listed: [:]
            )
        }
        let narrowed = try CLIRepositoryReport(
            groups, query: CLICleanupQuery(summaryOnly: true, pathPrefix: "~/code/r2"), home: "/h", snapshot: "s",
            listed: [:]
        )
        #expect(narrowed.groups.map(\.name) == ["r2"])
        #expect(narrowed.groups.first?.checkouts == nil)
    }

    @Test func byRepositoryIsAnOption() throws {
        let command = try CLIArguments.parse(["cleanup", "--by-repository", "--limit", "5"])
        var query = CLICleanupQuery(limit: 5)
        query.byRepository = true
        #expect(command == .send(CLIRequest(action: .cleanup, cleanupQuery: query), json: false))
    }
}
