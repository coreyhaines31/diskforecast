import AppKit
import SwiftUI

/// Standard macOS settings window: icon tabs in the toolbar, sized to each pane.
@MainActor
final class SettingsWindow {
    static let paneWidth: CGFloat = 520

    private let updater: Updater
    private let scan: ScanModel
    private let maintenance: MaintenanceController
    private let agent: SpaceAgent
    private let openPlan: () -> Void
    private var window: NSWindow?

    init(updater: Updater, scan: ScanModel, maintenance: MaintenanceController, agent: SpaceAgent,
         openPlan: @escaping () -> Void) {
        self.updater = updater
        self.scan = scan
        self.maintenance = maintenance
        self.agent = agent
        self.openPlan = openPlan
    }

    func showAgent() {
        show()
        (window?.contentViewController as? NSTabViewController)?.selectedTabViewItemIndex = 3
    }

    func showMaintenance() {
        show()
        (window?.contentViewController as? NSTabViewController)?.selectedTabViewItemIndex = 2
    }

    func show() {
        if window == nil {
            window = makeWindow()
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let tabs = SettingsTabController()
        tabs.tabStyle = .toolbar
        tabs.add("General", symbol: "gearshape", view: GeneralSettingsView(updater: updater))
        tabs.add("Scanning", symbol: "magnifyingglass", view: ScanningSettingsView(scan: scan))
        tabs.add("Maintenance", symbol: "calendar.badge.clock",
                 view: MaintenanceSettingsView(maintenance: maintenance, openPlan: openPlan))
        tabs.add("Agent", symbol: "terminal", view: AgentSettingsView(agent: agent, disk: maintenance.disk))
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}

private final class SettingsTabController: NSTabViewController {
    func add(_ title: String, symbol: String, view: some View) {
        let controller = NSHostingController(rootView: view.frame(width: SettingsWindow.paneWidth))
        controller.sizingOptions = .preferredContentSize
        controller.title = title
        let item = NSTabViewItem(viewController: controller)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        addTabViewItem(item)
    }
}
