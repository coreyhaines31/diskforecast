@testable import DiskForecastCore
import Foundation
import Testing

struct CLITargetPlanTests {
    let home = "/Users/me"
    let gigabyte: Int64 = 1_000_000_000
    let now = Date(timeIntervalSince1970: 1_790_000_000)

    private func entry(_ path: String, _ gigabytes: Int64, _ kind: ArtifactKind? = nil) -> CleanupEntry {
        CleanupEntry(path: home + "/" + path, bytes: gigabytes * gigabyte, rebuildable: kind)
    }

    private func item(
        _ id: String, _ group: CleanupGroup, _ entries: [CleanupEntry], action: CleanupAction = .trash
    ) -> CleanupItem {
        CleanupItem(id: id, title: id, explanation: "", group: group, action: action, entries: entries)
    }

    /// A list like the investigation's: rebuildable output, dependencies, a model, a recording, a
    /// tool-managed store, and chat media an app removes itself.
    private var items: [CleanupItem] {
        [
            item("xcode-derived-data", .safeToClear, [
                entry("Library/Developer/Xcode/DerivedData/App-a", 30, .derivedData),
                entry("Library/Developer/Xcode/DerivedData/Lib-b", 8)
            ]),
            item("stale-builds", .safeToClear, [
                entry("code/old/node_modules", 20, .nodeModules), entry("code/old/target", 12, .rustTarget)
            ]),
            item("package-caches", .safeToClear, [entry(".npm", 6)]),
            item("logs", .safeToClear, [entry("Library/Logs", 1)]),
            item("ollama", .worthALook, [entry(".ollama/models", 41)]),
            item("screen-recordings", .worthALook, [entry("Movies/Recording.mov", 50)]),
            item("pnpm-store", .worthALook, [entry("Library/pnpm/store", 15)], action: .useTool("pnpm")),
            item("whatsapp", .worthALook, [entry("Library/Group Containers/WhatsApp", 9)],
                 action: .useApp(name: "WhatsApp", bundleID: "net.whatsapp.WhatsApp"))
        ]
    }

    private func plan(
        _ items: [CleanupItem], free: Int64, target: CLIFreeSpaceTarget, scannedAt: Date? = nil,
        inUse: (CleanupEntry) -> String? = { _ in nil }, recovery: (CleanupEntry) -> CleanupRecovery? = { _ in nil }
    ) throws -> (CLICleanupReport, CLITargetPlan) {
        let query = CLICleanupQuery(target: target)
        let report = try CLICleanupReport(
            items: items, query: query, home: home, scannedAt: scannedAt ?? now, scanning: false, now: now
        )
        let plan = try CLITargetPlan(
            items: items, query: query, home: home, disk: (free * gigabyte, 1_000 * gigabyte), report: report,
            trashBytes: 3 * gigabyte, inUse: inUse, recovery: recovery
        )
        return (report, plan)
    }

    private func target(_ gigabytes: Int64, reserve: Int64? = nil, include: [String]? = nil) -> CLIFreeSpaceTarget {
        CLIFreeSpaceTarget(targetFreeBytes: gigabytes * gigabyte, reserveBytes: reserve.map { $0 * gigabyte },
                           include: include)
    }

    private func paths(_ plan: CLITargetPlan) -> [String] {
        plan.selected.map { String($0.path.dropFirst(home.count + 1)) }
    }

    @Test func reachesATargetWithTheCheapestToGetBackFirst() throws {
        let (report, plan) = try self.plan(items, free: 60, target: target(100, reserve: 10))
        #expect(plan.shortfallBytes == 50 * gigabyte)
        // What comes back on its own first, then a rebuild; no reinstall, model, or recording is needed.
        #expect(paths(plan) == [
            "Library/Developer/Xcode/DerivedData/App-a", "Library/Developer/Xcode/DerivedData/Lib-b", "Library/Logs",
            "code/old/target"
        ])
        #expect(plan.expectedBytes == 51 * gigabyte)
        #expect(plan.reachable && plan.remainingShortfallBytes == 0)
        #expect(plan.confidence == "medium")
        #expect(plan.snapshot == report.snapshot)
        #expect(report.candidates == nil)
        #expect(plan.selected[0].id == CLICleanupReport.candidateID(
            item: "xcode-derived-data", path: home + "/Library/Developer/Xcode/DerivedData/App-a"
        ))
        #expect(plan.selected.map(\.kind) == ["regenerable", "regenerable", "regenerable", "regenerable"])
        #expect(plan.commands == [
            "diskforecast trash " + plan.selected.map(\.id).joined(separator: " ") + " --inactive-only --yes",
            "diskforecast purge <batch> --yes --target 100GB --reserve 10GB"
        ])
        // The Trash it already holds is mentioned, never counted.
        #expect(plan.notes.contains { $0.contains("Trash already holds 3.0 GB") })
        // The plan's candidate IDs are what trash takes.
        let moved = try CLITrashTargets.entries(for: plan.selected.map(\.id), in: items, home: home)
        #expect(moved.map(\.path) == plan.selected.map(\.path))
    }

    @Test func leavesWhatRunningToolsUseAndSaysSo() throws {
        let busy = home + "/Library/Developer/Xcode/DerivedData/App-a"
        let (_, plan) = try self.plan(items, free: 60, target: target(100, reserve: 10)) {
            $0.path == busy ? "Xcode" : nil
        }
        #expect(!paths(plan).contains("Library/Developer/Xcode/DerivedData/App-a"))
        #expect(plan.excluded.first { $0.path == busy }?.program == "Xcode")
        #expect(plan.blockedBytes == 30 * gigabyte)
        // Without it, even the dependencies don't cover 50 GB.
        #expect(paths(plan).contains("code/old/node_modules"))
        #expect(!plan.reachable)
        #expect(plan.remainingShortfallBytes == 3 * gigabyte)
        #expect(plan.confidence == "low")
        #expect(plan.notes.contains { $0.contains("in use by Xcode") })
    }

    @Test func countsWhatSharedFilesWouldReallyGiveBack() throws {
        // node_modules hard-links a package store, and the DerivedData folder is mostly clones.
        let (_, plan) = try self.plan(items, free: 60, target: target(110), recovery: { entry in
            if entry.rebuildable == .nodeModules { return CleanupRecovery(expectedBytes: 0, basis: .shared) }
            if entry.rebuildable == .derivedData {
                return CleanupRecovery(expectedBytes: 18_000_000_000, basis: .measured)
            }
            return nil
        })
        // By size on the list, 57 GB would look like enough for 50 GB; expected, it's 45 GB.
        #expect(plan.selectedBytes == 57 * gigabyte)
        #expect(plan.expectedBytes == 45 * gigabyte)
        #expect(!plan.reachable && plan.remainingShortfallBytes == 5 * gigabyte)
        #expect(plan.selected.first { $0.recovery == "measured" }?.expectedBytes == 18 * gigabyte)
        #expect(!paths(plan).contains("code/old/node_modules"))
        #expect(plan.excluded.contains { $0.path.hasSuffix("node_modules") && $0.reason.contains("shares its files") })
    }

    @Test func reportsAnInventoryThatCanNotReachTheTargetWithoutChoosingUserData() throws {
        let (_, plan) = try self.plan(items, free: 10, target: target(200))
        #expect(plan.expectedBytes == 77 * gigabyte)
        #expect(!plan.reachable && plan.remainingShortfallBytes == 113 * gigabyte)
        #expect(Set(plan.selected.map(\.kind)) == ["regenerable", "dependency"])
        let decisions = Dictionary(uniqueKeysWithValues: plan.decisions.map { ($0.item, $0.kind) })
        #expect(decisions == [
            "screen-recordings": "userData", "ollama": "model", "pnpm-store": "toolManaged", "whatsapp": "appNative"
        ])
        let store = plan.decisions.first { $0.item == "pnpm-store" }
        #expect(store?.cost.contains("diskforecast reclaim pnpm-store") == true)
        // Opting in to models adds them, and still never the recording.
        let (_, withModels) = try self.plan(items, free: 10, target: target(200, include: ["models"]))
        #expect(withModels.selected.contains { $0.kind == "model" })
        #expect(withModels.remainingShortfallBytes == 72 * gigabyte)
        #expect(!withModels.selected.contains { $0.item == "screen-recordings" })
    }

    @Test func neverCountsOverlappingCandidatesTwice() throws {
        let nested = [
            item("stale-builds", .safeToClear, [entry("p/target", 10, .rustTarget)]),
            item("idle-build-output", .safeToClear, [entry("p/target/debug", 4)])
        ]
        let (_, plan) = try self.plan(nested, free: 88, target: target(100))
        #expect(paths(plan) == ["p/target/debug"])
        #expect(plan.excluded.map(\.reason) == ["Overlaps \(home)/p/target/debug, already in the plan, so it isn't "
            + "counted twice."])
        #expect(plan.expectedBytes == 4 * gigabyte)
    }

    @Test func aMetTargetNeedsNothingAndAStaleListSaysToMeasureFirst() throws {
        let (_, met) = try self.plan(items, free: 150, target: target(100))
        #expect(met.shortfallBytes == 0 && met.selected.isEmpty && met.commands.isEmpty && met.reachable)
        let old = now.addingTimeInterval(-13 * 3_600)
        let (_, stale) = try self.plan(items, free: 90, target: target(100), scannedAt: old)
        #expect(stale.confidence == "low")
        #expect(stale.commands.first == "diskforecast scan --wait")
        #expect(throws: CLIUsageError.self) { try self.plan(items, free: 90, target: target(1_000)) }
    }

    @Test func readsTargetsFromTheCommandLine() throws {
        let cleanup = try CLIArguments.parse(
            ["cleanup", "--target", "100GB", "--reserve", "10GB", "--include", "models"]
        )
        let query = CLICleanupQuery(target: target(100, reserve: 10, include: ["models"]))
        #expect(cleanup == .send(CLIRequest(action: .cleanup, cleanupQuery: query), json: false))
        let purge = try CLIArguments.parse(["purge", "20261207-143012-3fa9c1", "--yes", "--target", "100GB"])
        #expect(purge == .send(
            CLIRequest(action: .purge, confirmed: true, batch: "20261207-143012-3fa9c1"), json: false,
            target: target(100)
        ))
        #expect(throws: CLIUsageError.self) { try CLIArguments.parse(["cleanup", "--reserve", "10GB"]) }
        #expect(throws: CLIUsageError.self) { try CLIArguments.parse(["cleanup", "--target", "9", "--json"]) }
        #expect(throws: CLIUsageError.self) {
            try CLIArguments.parse(["cleanup", "--target", "100GB", "--include", "recordings"])
        }
    }

    @Test func saysHowFarFreeSpaceIsFromTheTargetAfterAPurge() {
        let short = CLITargetProgress(target: target(100, reserve: 10), freeBytes: 96 * gigabyte)
        #expect(!short.met && short.remainingShortfallBytes == 14 * gigabyte)
        #expect(short.line == "Now 96 GB free: 14 GB short of 100 GB plus a 10 GB reserve.")
        #expect(CLITargetProgress(target: target(100), freeBytes: 101 * gigabyte).met)
    }
}
