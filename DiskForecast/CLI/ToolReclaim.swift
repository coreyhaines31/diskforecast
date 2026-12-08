import AppKit
import DiskForecastCore
import Foundation

/// Checks what tool-reclaimed cleanup items need, and runs a tool's own cleanup for
/// `diskforecast reclaim <id> --yes`. Runs the program directly with its arguments, never through a
/// shell, and never starts Docker or anything else that isn't already running.
@MainActor
enum ToolReclaim {
    /// Where Docker listens when it's running. Connecting to one starts nothing.
    static var dockerSockets: [String] {
        let home = URL.homeDirectory.path(percentEncoded: false)
        return ["\(home)/.docker/run/docker.sock", "\(home)/.orbstack/run/docker.sock", "/var/run/docker.sock"]
    }

    /// The items with their prerequisites checked: which programs and apps are here, and whether
    /// Docker is running.
    static func checked(_ items: [CLICleanupItem]) -> [CLICleanupItem] {
        items.map { item in
            var item = item
            item.maintenance = item.maintenance.map(check)
            return item
        }
    }

    static func check(_ maintenance: CLIMaintenance) -> CLIMaintenance {
        var maintenance = maintenance
        for prerequisite in maintenance.prerequisites {
            switch prerequisite.kind {
            case .executable:
                let path = executable(prerequisite.name)
                let detail = path == nil ? "\(prerequisite.name) isn't installed in the usual places." : nil
                maintenance.check(prerequisite.name, met: path != nil, path: path, detail: detail)
            case .app:
                let url = maintenance.bundleID.flatMap {
                    NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0)
                }
                maintenance.check(prerequisite.name, met: url != nil, path: url?.path(percentEncoded: false),
                                  detail: url == nil ? "\(prerequisite.name) isn't installed." : nil)
            case .daemon:
                let socket = dockerSockets.first(where: CLIServer.isAnswering)
                maintenance.check(prerequisite.name, met: socket != nil, path: socket, detail: socket == nil
                    ? "Docker isn't running. Start it yourself to inspect or prune; Disk Forecast never starts it."
                    : nil)
            }
        }
        return maintenance
    }

    private static func executable(_ tool: String) -> String? {
        tool == "docker" ? Tools.docker : ToolCache.executable(named: tool)
    }

    /// Without `confirmed`, says what would run and what's missing. With it, runs the tool's own
    /// cleanup and measures how much free space came back.
    static func reclaim(_ id: String, confirmed: Bool, scan: ScanModel, disk: DiskStatus) async -> CLIResponse {
        guard let item = scan.items.first(where: { $0.id == id }) else {
            return CLIResponse(error: "\(id) isn't on the cleanup list. Run diskforecast cleanup to see the IDs.")
        }
        var maintenance = check(CLIMaintenance(item))
        switch maintenance.kind {
        case .trash:
            return CLIResponse(error: "\(item.title) goes to the Trash. Preview it with: diskforecast trash \(id)")
        case .openApp:
            return CLIResponse(error: "\(item.title) is reclaimed in \(maintenance.app ?? "its app") itself. "
                + "Open it with: diskforecast cleanup, or the Cleanup window.")
        case .toolCommand: break
        }
        guard let operation = maintenance.operation, let program = maintenance.tool.flatMap(executable) else {
            let report = CLIReclaimReport(id: id, confirmed: false, maintenance: maintenance)
            return response(report, error: "There's no command Disk Forecast can run for \(item.title).")
        }
        let environment = ["PATH": (program as NSString).deletingLastPathComponent + ":" + Shell.searchPath]
        if maintenance.tool == "docker", maintenance.missing.isEmpty,
           let estimate = await dockerEstimate(program, bytes: item.bytes) {
            maintenance.reclaim = estimate
        }
        var report = CLIReclaimReport(id: id, confirmed: false, maintenance: maintenance, executable: program)
        if let missing = maintenance.missing.first {
            return response(report, error: missing.detail)
        }
        guard confirmed else { return response(report) }
        guard scan.activity == nil, !scan.isScanning else {
            return CLIResponse(
                error: "A scan or cleanup is already running. Let it finish, then try again.", busy: true
            )
        }
        scan.activity = "Running \(operation.argv.joined(separator: " "))…"
        defer { scan.activity = nil }
        disk.refresh()
        let before = disk.freeBytes
        let output = await Shell.run(
            program, Array(operation.argv.dropFirst()), environment: environment, timeout: Shell.fixTimeout
        )
        disk.refresh()
        report.confirmed = true
        report.record(status: output.status, output: output.text, before: before, after: disk.freeBytes)
        disk.recordRecovered(report.measuredReclaimedBytes ?? 0)
        var answer = response(report, error: output.succeeded ? nil : "\(operation.argv.joined(separator: " ")) "
            + "didn't finish: " + output.text.trimmingCharacters(in: .whitespacesAndNewlines).suffix(300))
        answer.notes = ["The cleanup list still shows the sizes from the last scan. Measure again with: "
            + "diskforecast scan --wait"]
        return answer
    }

    /// What `docker system df` says a prune would free. Only asked while Docker is running.
    private static func dockerEstimate(_ docker: String, bytes: Int64) async -> CLIReclaimEstimate? {
        let output = await Shell.run(docker, ["system", "df", "--format", "{{json .}}"])
        let usage = Docker.parse(output.text)
        guard output.succeeded, !usage.isEmpty else { return nil }
        return .eligible(
            usage.reduce(0) { $0 + $1.reclaimableBytes }, of: bytes,
            note: "What docker system df says is unused. A prune can free less: volumes stay."
        )
    }

    private static func response(_ report: CLIReclaimReport, error: String? = nil) -> CLIResponse {
        var response = CLIResponse(error: error)
        response.reclaim = report
        return response
    }
}
