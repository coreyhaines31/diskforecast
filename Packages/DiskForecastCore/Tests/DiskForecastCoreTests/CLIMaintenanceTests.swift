@testable import DiskForecastCore
import Foundation
import Testing

struct CLIMaintenanceTests {
    private func item(_ id: String, _ action: CleanupAction, bytes: Int64 = 10_300_000_000) -> CleanupItem {
        CleanupItem(
            id: id, title: id, explanation: "", group: .worthALook, action: action,
            entries: [CleanupEntry(path: "/Users/me/\(id)", bytes: bytes)]
        )
    }

    @Test func aPruneHasNoEstimateBecauseTheStoreSizeIsntOne() throws {
        let pnpm = CLIMaintenance(item("pnpm-store", .useTool("pnpm")))
        #expect(pnpm.kind == .toolCommand)
        #expect(pnpm.inspect == ["pnpm", "store", "path"])
        let operation = try #require(pnpm.operation)
        #expect(operation.argv == ["pnpm", "store", "prune"])
        #expect(operation.runWith == ["diskforecast", "reclaim", "pnpm-store", "--yes"])
        #expect(operation.effect == .prune && !operation.reversible && operation.needsConfirmation)
        #expect(pnpm.reclaim.logicalBytes == 10_300_000_000)
        #expect(pnpm.reclaim.estimate == .unknown && pnpm.reclaim.estimatedBytes == nil)
        #expect(pnpm.prerequisites.map(\.name) == ["pnpm"] && pnpm.prerequisites[0].state == .unknown)
    }

    @Test func aClearIsExpectedToFreeItsSize() {
        let goModules = CLIMaintenance(item("go-modules", .useTool("go"), bytes: 3_000))
        #expect(goModules.operation?.argv == ["go", "clean", "-modcache"])
        #expect(goModules.operation?.effect == .clear)
        #expect(goModules.reclaim.estimate == .eligible && goModules.reclaim.estimatedBytes == 3_000)
    }

    @Test func dockerNeedsToBeRunningAndNeverDeletesItsDiskImage() throws {
        let docker = CLIMaintenance(item("docker", .useTool("docker")))
        #expect(docker.prerequisites.map(\.kind) == [.executable, .daemon])
        #expect(docker.inspect == ["docker", "system", "df"])
        let operation = try #require(docker.operation)
        // Not the volume-removing prune, and nothing that names the disk image file.
        #expect(operation.argv == ["docker", "system", "prune", "-f"])
        #expect(!operation.argv.contains("--volumes") && !operation.argv.contains { $0.contains("/") })
        #expect(operation.consequences.contains("volumes"))
        #expect(docker.reclaim.estimate == .unknown)
    }

    @Test func trashAndAppItemsSayHowTheyreReclaimed() {
        let logs = CLIMaintenance(item("logs", .trash, bytes: 500))
        #expect(logs.kind == .trash)
        #expect(logs.operation?.argv == ["diskforecast", "trash", "logs", "--yes"])
        #expect(logs.operation?.reversible == true && logs.operation?.runWith == nil)
        #expect(logs.reclaim.estimatedBytes == 500)
        let chats = CLIMaintenance(item("messages", .useApp(name: "Messages", bundleID: "com.apple.MobileSMS")))
        #expect(chats.kind == .openApp && chats.app == "Messages")
        #expect(chats.operation?.argv == ["/usr/bin/open", "-b", "com.apple.MobileSMS"])
        #expect(chats.operation?.effect == .open)
        #expect(chats.reclaim.estimate == .unknown)
        // A tool Disk Forecast has no safe command for leaves the choice to the person.
        #expect(CLIMaintenance(item("other", .useTool("thing"))).operation == nil)
    }

    @Test func checkedPrerequisitesSayWhatsMissing() {
        var docker = CLIMaintenance(item("docker", .useTool("docker")))
        docker.check("docker", met: true, path: "/usr/local/bin/docker")
        docker.check("Docker", met: false, detail: "Docker isn't running.")
        docker.check("nothing", met: true)
        #expect(docker.prerequisites.map(\.state) == [.met, .missing])
        #expect(docker.prerequisites[0].path == "/usr/local/bin/docker")
        #expect(docker.missing.map(\.detail) == ["Docker isn't running."])
    }

    @Test func measuredReclaimIsWhatFreeSpaceGained() {
        var report = CLIReclaimReport(id: "pnpm-store", confirmed: true, maintenance: CLIMaintenance(
            item("pnpm-store", .useTool("pnpm"))
        ))
        report.record(status: 0, output: String(repeating: "x", count: 5_000), before: 1_000, after: 9_000_000)
        #expect(report.measuredReclaimedBytes == 8_999_000)
        #expect(report.output?.count == 2_000)
        // Something else filling the disk meanwhile isn't a negative reclaim.
        report.record(status: 0, output: "", before: 5_000, after: 4_000)
        #expect(report.measuredReclaimedBytes == 0)
    }

    @Test func cleanupItemsCarryTheirGuidanceAndOldRepliesStillDecode() throws {
        let encoded = try CLIProtocol.encoder().encode(CLICleanupItem(item("pnpm-store", .useTool("pnpm"))))
        let json = try #require(String(bytes: encoded, encoding: .utf8))
        #expect(json.contains(#""argv":["pnpm","store","prune"]"#))
        #expect(json.contains(#""estimate":"unknown""#))
        let old = #"{"id":"a","title":"A","explanation":"","group":"safeToClear","bytes":1,"entries":[]}"#
        let decoded = try CLIProtocol.decoder().decode(CLICleanupItem.self, from: Data(old.utf8))
        #expect(decoded.maintenance == nil)
    }
}

struct CLICapabilitiesTests {
    @Test func listsWhatTheAppSupports() throws {
        let capabilities = CLICapabilities.app(version: "2.0")
        #expect(capabilities.protocolVersion == CLIProtocol.version)
        // diskforecast purge <batch> deletes a named trash batch, so the command can purge.
        #expect(capabilities.trashPurge)
        let purge = try #require(capabilities.operations.first { $0.name == "purge" })
        #expect(purge.usage == "diskforecast purge <batch> [--yes] [--target <size> [--reserve <size>]] [--json]")
        #expect(purge.changesThings && purge.needsConfirmation)
        let names = capabilities.operations.map(\.name)
        #expect(Set(["status", "cleanup", "trash", "reclaim", "capabilities"]).isSubset(of: Set(names)))
        let confirmed = capabilities.operations.filter(\.needsConfirmation).map(\.name)
        #expect(confirmed.sorted() == ["purge", "reclaim", "trash"])
        // Every request the app takes is listed, so nothing it supports goes unmentioned.
        let actions = ["status", "changes", "cleanup", "scan", "trash", "undo", "open", "capabilities", "reclaim",
                       "purge", "usage", "cloud-storage"]
        for action in actions { #expect(CLIRequest.Action(rawValue: action) != nil && names.contains(action)) }
    }

    @Test func saysWhereTheAppAndCommandDiffer() {
        #expect(CLICapabilities.mismatches(app: "2.0", appProtocol: 2, cli: "2.0", cliProtocol: 2).isEmpty)
        #expect(CLICapabilities.protocolNote(appProtocol: nil, cliProtocol: 2)?.contains("older") == true)
        #expect(CLICapabilities.protocolNote(appProtocol: 3, cliProtocol: 2)?.contains("left out") == true)
        #expect(CLICapabilities.protocolNote(appProtocol: 1, cliProtocol: 2)?.contains("refused") == true)
        let both = CLICapabilities.mismatches(app: "1.9", appProtocol: 1, cli: "2.0", cliProtocol: 2)
        #expect(both.count == 2)
        var capabilities = CLICapabilities.app(version: "2.0")
        capabilities.compare(cliVersion: "2.1")
        #expect(capabilities.cliProtocolVersion == CLIProtocol.version)
        #expect(capabilities.mismatches == ["The running Disk Forecast is 2.0 and this command is 2.1."])
    }

    @Test func readsTheNewCommands() throws {
        let parse = { (line: String) throws(CLIUsageError) in
            try CLIArguments.parse(line.split(separator: " ").map(String.init))
        }
        #expect(try parse("capabilities --json") == .send(CLIRequest(action: .capabilities), json: true))
        #expect(try parse("reclaim pnpm-store") == .send(
            CLIRequest(action: .reclaim, targets: ["pnpm-store"], confirmed: false), json: false
        ))
        #expect(try parse("reclaim docker --yes --json") == .send(
            CLIRequest(action: .reclaim, targets: ["docker"], confirmed: true), json: true
        ))
        #expect(throws: CLIUsageError.self) { try parse("reclaim") }
        #expect(throws: CLIUsageError.self) { try parse("reclaim a b") }
        #expect(throws: CLIUsageError.self) { try parse("capabilities extra") }
    }
}
