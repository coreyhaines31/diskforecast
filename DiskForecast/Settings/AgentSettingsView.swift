import SwiftUI

struct AgentSettingsView: View {
    @Bindable var agent: SpaceAgent
    let disk: DiskStatus

    var body: some View {
        Form {
            Section {
                if disk.capacityBytes > 0 {
                    LabeledContent("Current usage", value: 1 - disk.percentFree,
                                   format: .percent.precision(.fractionLength(1)))
                }
                Stepper(value: $agent.percent, in: 1...99) {
                    LabeledContent("Run at or below", value: "\(agent.percent)% free")
                }
                Picker("Agent", selection: $agent.client) {
                    ForEach(SpaceAgent.Client.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                if agent.client == .custom {
                    Button("Choose Executable…") {
                        let panel = NSOpenPanel()
                        if panel.runModal() == .OK, let url = panel.url { agent.customPath = url.path }
                    }
                    Text("Choose a trusted program that reads a prompt on stdin and prints advice on stdout. "
                         + "It runs with your permissions and can change files.")
                        .font(.callout)
                }
                if let path = agent.executable {
                    Text(path).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                } else {
                    Text(agent.client == .custom ? "Choose a runnable file." : "Install \(agent.client.rawValue) "
                         + "and sign in from Terminal first.").foregroundStyle(.orange)
                }
            } header: {
                Text("Low-space rule")
            } footer: {
                Text("At \(100 - agent.percent)% used, scan your home folder and ask how to reach "
                     + "\(agent.percent + 1)% free. The rule resets above \(agent.percent)% free. "
                     + (agent.enabled ? "Turn off the rule to edit it." : "Checks immediately when enabled."))
            }
            .disabled(agent.enabled || agent.progress != nil)
            Section {
                Toggle("Automatically ask my agent for a cleanup plan", isOn: $agent.enabled)
                    .disabled(!agent.enabled && (agent.executable == nil || agent.progress != nil))
                    .onChange(of: agent.enabled) { if agent.enabled { disk.refresh() } }
                Text("Your agent receives disk usage, folder names, paths and cleanup estimates. "
                     + "It may send them to its provider and incur charges. Disk Forecast asks for advice only.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Section("Analysis") {
                Text(agent.progress ?? agent.result ?? "No analysis yet.")
                if FileManager.default.fileExists(atPath: agent.report.path) {
                    Button("Open Last Report") { NSWorkspace.shared.open(agent.report) }
                }
            }
        }
        .formStyle(.grouped)
        .frame(height: 640)
    }
}
