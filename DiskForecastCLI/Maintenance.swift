import DiskForecastCore
import Foundation

/// The command, what it needs, and what it's expected to give back.
func describe(_ maintenance: CLIMaintenance) -> [String] {
    var lines: [String] = []
    if let operation = maintenance.operation {
        let runWith = operation.runWith.map { " (run it with: \($0.joined(separator: " ")))" } ?? ""
        lines.append("Command: \(operation.argv.joined(separator: " "))\(runWith)")
        lines.append(operation.consequences)
    }
    if let inspect = maintenance.inspect { lines.append("Look first with: \(inspect.joined(separator: " "))") }
    for missing in maintenance.missing { lines.append("Needs: \(missing.detail)") }
    let estimate = maintenance.reclaim
    lines.append(estimate.estimatedBytes.map { "Expected to free about \(Bytes.format($0)). \(estimate.note)" }
        ?? "No estimate of what it frees. \(estimate.note)")
    return lines
}

func describe(_ reclaim: CLIReclaimReport) -> String {
    var lines: [String] = []
    if reclaim.confirmed {
        let command = reclaim.maintenance.operation?.argv.joined(separator: " ") ?? reclaim.id
        lines.append("Ran \(command).")
        if let gained = reclaim.measuredReclaimedBytes {
            lines.append(gained > 0 ? "Free space grew by \(Bytes.format(gained))." : "Free space hasn't grown yet.")
        }
    } else {
        lines.append(contentsOf: describe(reclaim.maintenance))
        if reclaim.maintenance.missing.isEmpty { lines.append("Run it again with --yes to run it.") }
    }
    return lines.joined(separator: "\n")
}

func describe(_ capabilities: CLICapabilities) -> String {
    let protocolVersion = capabilities.protocolVersion.map(String.init) ?? "unknown"
    var lines = ["Disk Forecast \(capabilities.appVersion ?? "unknown"), "
        + "command \(capabilities.cliVersion ?? "unknown"), protocol \(protocolVersion)."]
    lines += capabilities.mismatches
    lines += capabilities.operations.map { "  \($0.usage)" + ($0.needsConfirmation ? "  (asks for --yes)" : "") }
    lines.append(capabilities.trashPurge
        ? "purge deletes one named trash batch for good. Emptying the whole Trash is only in the app."
        : "Emptying the Trash is only in the app. Nothing here deletes outright.")
    return lines.joined(separator: "\n")
}

/// Says when the app and this command don't match, and answers `capabilities` even from an app too
/// old to know it.
func checkVersions(_ response: inout CLIResponse, for request: CLIRequest) {
    let cliVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    guard request.action == .capabilities else {
        if let note = CLICapabilities.protocolNote(appProtocol: response.protocolVersion) {
            response.notes.append(note)
        }
        return
    }
    var capabilities = response.capabilities
        ?? CLICapabilities(appVersion: response.appVersion, protocolVersion: response.protocolVersion,
                           operations: [], trashPurge: false, mismatches: [])
    capabilities.compare(cliVersion: cliVersion)
    response.capabilities = capabilities
    response.error = nil
}

/// What `reclaim` and `capabilities` answered, for people.
func maintenanceSections(_ response: CLIResponse) -> [String] {
    [response.reclaim.map(describe), response.capabilities.map(describe)].compactMap { $0 }
}
