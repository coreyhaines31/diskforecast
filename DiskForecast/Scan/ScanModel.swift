import AppKit
import DiskForecastCore
import Observation

/// Scans the home folder and keeps the cleanup list that comes out of it.
@MainActor
@Observable
final class ScanModel {
    enum State: Equatable {
        case idle
        case scanning(files: Int)
        case done
    }

    private(set) var state = State.idle
    private(set) var result: ScanResult?
    private(set) var items: [CleanupItem] = []
    private(set) var scannedWithFullDiskAccess = false
    private(set) var finishedAt: Date?
    /// Folders still being measured on their own, usually because macOS is asking permission.
    private(set) var pendingFolders: [String] = []
    /// What's in the Trash, measured after each scan and each change to it. Nil until measured, or
    /// without Full Disk Access, which reading the Trash needs. It may be out of date while
    /// `trash.state` is changed or measuring.
    var trashBytes: Int64? { trash.bytes }
    /// The Trash's size and how sure it is, kept up to date as Finder and other apps change it.
    var trash = TrashTracker()
    /// Claude Code's temp folder, scanned beside the home folder since it's outside it.
    private var agentScratch: ScanResult?
    /// The user's own temp folder, $TMPDIR, scanned beside the home folder for the same reason.
    private var userTemp: ScanResult?
    /// Worktrees' pull requests by path, from the last check. Empty while checks are off.
    private var pullRequests: [String: PullRequestState] = [:]
    /// The size of /Applications, measured beside the home folder for the storage meter. Nil until measured.
    private(set) var applicationsBytes: Int64?
    /// The running scan, or the last one, for the `diskforecast` command.
    private(set) var job: CLIScanJob?
    /// Entries measured again on their own since the last scan, by path.
    private(set) var entryMeasuredAt: [String: Date] = [:]
    /// Something slow underway that the menu should mention, like emptying the Trash.
    var activity: String? {
        didSet { onChange?() }
    }
    /// The Cleanup item to scroll to and open, set when the menu sends someone to it.
    var focusedItem: String?
    private var generation = 0
    var onChange: (() -> Void)?
    /// Called with each complete result, including after a separately measured folder is added.
    var onFinished: ((ScanResult) -> Void)?
    var onReady: (() -> Void)?
    /// When the Trash was measured, while nothing has changed in it since.
    var trashMeasuredAt: Date? { trash.isCurrent ? trash.measuredAt : nil }
    @ObservationIgnored var trashWatcher: TrashWatcher?
    @ObservationIgnored var trashMeasureTask: Task<Void, Never>?

    private var scanner: DiskScanner?
    private var progressTimer: Timer?
    private var scheduleTimer: Timer?
    private var scanIsAutomatic = false
    let home: String = {
        let path = URL.homeDirectory.path(percentEncoded: false)
        return path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    }()

    var isScanning: Bool {
        if case .scanning = state { return true }
        return false
    }

    var safeToClear: [CleanupItem] {
        items.filter { $0.group == .safeToClear && $0.action == .trash }
    }

    var safeToClearBytes: Int64 {
        safeToClear.reduce(0) { $0 + $1.bytes }
    }

    /// Scans now, then about twice a day. A scan nobody asked for runs at background priority, and
    /// one that falls due on battery waits for the charger, unless the last scan is over a day and a half old.
    func start() {
        scan(automatic: true)
        guard scheduleTimer == nil else { return }
        scheduleTimer = Timer.scheduledTimer(withTimeInterval: 30 * 60, repeats: true) { _ in
            MainActor.assumeIsolated {
                self.scanIfDue()
                if self.activity == nil { self.measureTrash() }
            }
        }
        scheduleTimer?.tolerance = 300
    }

    private func scanIfDue() {
        guard let finishedAt else { return }
        let age = Date().timeIntervalSince(finishedAt)
        guard age >= 12 * 3_600 else { return }
        guard !PowerSource.isOnBattery || age >= 36 * 3_600 else { return }
        scan(automatic: true)
    }

    /// `automatic` is for scans nobody is waiting on: they yield the fast cores and the disk. Asking for a
    /// scan during a slow automatic one restarts it at full speed.
    func scan(automatic: Bool = false) {
        guard activity == nil else { return }
        if isScanning {
            guard !automatic, scanIsAutomatic else { return }
            scanner?.cancel()
            progressTimer?.invalidate()
        }
        scanIsAutomatic = automatic
        let priority: QualityOfService = automatic ? .background : .utility
        #if DEBUG
        if DemoMode.isOn {
            result = Demo.scan(home: home)
            items = Demo.cleanupItems(home: home)
            applicationsBytes = Demo.applicationsBytes
            scannedWithFullDiskAccess = true
            finishedAt = Date()
            state = .done
            measureTrash()
            onChange?()
            return
        }
        #endif
        generation += 1
        let generation = generation
        let fullAccess = FullDiskAccess.isGranted
        let protected = fullAccess
            ? FullDiskAccess.alwaysSkipped(home: home) : FullDiskAccess.protectedFolders(home: home)
        let separate = fullAccess ? [] : FullDiskAccess.promptedFolders(home: home)
        let scanner = DiskScanner(options: .init(
            root: URL(filePath: home), excludedPaths: protected.union(separate), priority: priority
        ))
        self.scanner = scanner
        pendingFolders = separate
        state = .scanning(files: 0)
        onChange?()
        showProgress(of: scanner, automatic: automatic)
        Task {
            async let scratch = Self.scanAgentScratch(priority: priority)
            async let temp = Self.scanUserTemp(priority: priority)
            async let applications = Self.measureApplications(priority: priority)
            let result = await scanner.scan()
            let scratchResult = await scratch
            let tempResult = await temp
            let applicationsResult = await applications
            guard generation == self.generation else { return }
            agentScratch = scratchResult
            userTemp = tempResult
            applicationsBytes = applicationsResult
            await finish(result: result, fullAccess: fullAccess)
        }
        scanSeparately(separate, excluding: protected, priority: priority, generation: generation)
    }

    /// Starts a new job for the `diskforecast` command and keeps its counts current.
    private func showProgress(of scanner: DiskScanner, automatic: Bool) {
        job = CLIScanJob(id: CLIScanJob.newID(), automatic: automatic, startedAt: Date())
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            MainActor.assumeIsolated {
                guard self.isScanning else { return }
                let progress = scanner.progress
                self.job?.record(
                    files: progress.files, bytes: progress.bytes, directories: progress.directories, at: Date()
                )
                self.state = .scanning(files: progress.files)
                self.onChange?()
            }
        }
    }

    /// Folders macOS guards with a prompt, measured on their own so a pending prompt doesn't hold up the rest.
    private func scanSeparately(_ folders: [String], excluding protected: Set<String>,
                                priority: QualityOfService, generation: Int) {
        for folder in folders {
            Task {
                let branch = await DiskScanner(options: .init(
                    root: URL(filePath: folder), excludedPaths: protected, priority: priority
                )).scan()
                await graft(branch, folder: folder, generation: generation)
            }
        }
    }

    private func finish(result: ScanResult, fullAccess: Bool) async {
        progressTimer?.invalidate()
        scanner = nil
        job?.enter(.listing, at: Date())
        self.result = result
        entryMeasuredAt = [:]
        scannedWithFullDiskAccess = fullAccess
        onFinished?(result)
        finishedAt = Date()
        await rebuildItems()
        state = .done
        job?.enter(.done, at: Date())
        onChange?()
        await refreshTrash()
        onReady?()
        checkPullRequests()
    }

    private nonisolated static func scanAgentScratch(priority: QualityOfService) async -> ScanResult? {
        guard FileManager.default.fileExists(atPath: AgentScratch.folder) else { return nil }
        return await DiskScanner(options: .init(root: URL(filePath: AgentScratch.folder), priority: priority)).scan()
    }

    private nonisolated static func scanUserTemp(priority: QualityOfService) async -> ScanResult? {
        guard FileManager.default.fileExists(atPath: UserTemp.folder) else { return nil }
        return await DiskScanner(options: .init(root: URL(filePath: UserTemp.folder), priority: priority)).scan()
    }

    private nonisolated static func measureApplications(priority: QualityOfService) async -> Int64? {
        let result = await DiskScanner(options: .init(root: URL(filePath: "/Applications"), priority: priority)).scan()
        return result.tree.directoryCount > 0 ? result.tree.totalSize : nil
    }

    /// Adds a separately measured folder once both it and the main scan are done.
    private func graft(_ branch: ScanResult, folder: String, generation: Int) async {
        while generation == self.generation && isScanning {
            try? await Task.sleep(for: .milliseconds(500))
        }
        guard generation == self.generation, let result else { return }
        let grafted = result.grafting(branch)
        self.result = grafted
        pendingFolders.removeAll { $0 == folder }
        onFinished?(grafted)
        await rebuildItems()
        onChange?()
    }

    private func rebuildItems() async {
        guard let result else { return }
        let pullRequests = pullRequests
        let catalog = CleanupCatalog(
            home: home, staleAfterDays: Preferences.staleAfterDays, agentScratch: agentScratch, userTemp: userTemp,
            pullRequest: { pullRequests[$0] }
        )
        items = await Task.detached(priority: .utility) { catalog.items(from: result) }.value
    }

    /// Rebuilds the list from the last scan, after a setting that shapes it changes.
    func rebuildCleanupList() {
        guard !isScanning else { return }
        Task {
            await rebuildItems()
            onChange?()
        }
    }

    /// Asks gh about the worktrees' pull requests when that's turned on, then adds them to the
    /// list. The list is already up without them, so a slow or failed check never holds it back.
    func checkPullRequests() {
        guard Preferences.checksPullRequests else {
            guard !pullRequests.isEmpty else { return }
            pullRequests = [:]
            rebuildCleanupList()
            return
        }
        guard let worktrees = result?.worktrees, !worktrees.isEmpty else { return }
        Task {
            let states = await PullRequestChecks.states(of: worktrees)
            guard Preferences.checksPullRequests else { return }
            pullRequests = states
            rebuildCleanupList()
        }
    }

    /// Takes trashed entries off the list without waiting for the next scan.
    func remove(_ paths: Set<String>) {
        items = items.compactMap { item in
            let kept = item.entries.filter { !paths.contains($0.path) }
            guard !kept.isEmpty else { return nil }
            return CleanupItem(
                id: item.id, title: item.title, explanation: item.explanation,
                group: item.group, action: item.action, entries: kept
            )
        }
        onChange?()
    }
}

extension ScanModel {
    /// Stops the scan while it's still walking folders. Its partial result is dropped before anything
    /// is saved, so the last complete scan, its cleanup list, and the saved folder sizes stay as they were.
    func cancelScan() -> Bool {
        guard isScanning, let scanner else { return false }
        scanner.cancel()
        progressTimer?.invalidate()
        self.scanner = nil
        // The scan's task and any folders measured on their own check this and drop what they found.
        generation += 1
        pendingFolders = []
        state = result == nil ? .idle : .done
        job?.enter(.cancelled, at: Date())
        onChange?()
        return true
    }

    /// Measures the named entries again and updates the list. Returns the items they're in.
    func refresh(_ targets: [String]) async throws(CLIUsageError) -> [CleanupItem] {
        let entries = try CleanupRefresh.entries(for: targets, in: items, home: home)
        let sizes = await Task.detached(priority: .userInitiated) { CleanupRefresh.measure(entries) }.value
        let paths = Set(entries.map(\.path))
        items = CleanupRefresh.applying(sizes, measured: paths, to: items)
        let now = Date()
        for path in sizes.keys { entryMeasuredAt[path] = now }
        onChange?()
        return items.filter { $0.entries.contains { paths.contains($0.path) } }
    }

    func measureTrash() {
        Task { await refreshTrash() }
    }

    /// Measures the Trash, unless a measurement is already running. A change noticed while it runs
    /// gets its own measurement once changes stop.
    func refreshTrash() async {
        guard trash.begin(at: Date()) else { return }
        let outcome: TrashTracker.Outcome
        #if DEBUG
        if DemoMode.isOn {
            trash.finish(.bytes(8_400_000_000), at: Date())
            return
        }
        #endif
        if FullDiskAccess.isGranted {
            outcome = await TrashTracker.measure(TrashBin(home: home).folder)
        } else {
            outcome = .unreadable(reason: "Reading the Trash needs Full Disk Access. Turn it on in System Settings "
                + "› Privacy & Security › Full Disk Access.")
        }
        trash.finish(outcome, at: Date())
        onChange?()
        watchTrash()
        scheduleTrashMeasurement()
    }

    func refreshForMaintenance() async -> Bool {
        guard activity == nil else { return false }
        scan()
        let expected = generation
        let deadline = Date().addingTimeInterval(300)
        while isScanning || !pendingFolders.isEmpty || trash.measuring {
            guard generation == expected, Date() < deadline, !Task.isCancelled else { return false }
            try? await Task.sleep(for: .milliseconds(250))
        }
        guard generation == expected, result != nil else { return false }
        await refreshTrash()
        return true
    }
}

extension ScanModel {
    /// Measures the Trash now and returns what it holds, nil when it can't be read. A measurement
    /// already running may have started before the latest change, so this waits for it and
    /// measures again.
    func measureTrashNow() async -> Int64? {
        while trash.measuring {
            try? await Task.sleep(for: .milliseconds(100))
        }
        await refreshTrash()
        return trashBytes
    }
}
