import DiskForecastCore
import Foundation

let usage = """
diskforecast: check when your Mac's disk will be full, see what's filling it, and reclaim space, from \
the terminal.

Usage:
  diskforecast status [--need <size>] [--json]
  diskforecast changes [--days 7] [--json]
  diskforecast cleanup [--summary] [--group <g>] [--id <id>] [--path <dir>] [--min-size <size>]
                       [--eligible] [--limit <n>] [--cursor <c>] [--candidate <id>]
                       [--by-repository] [--json]
  diskforecast scan [--wait] [--timeout <90s|5m>] [--job <id>] [--jsonl] [--json]
  diskforecast scan --cancel [--json]
  diskforecast scan <id or path>... [--json]
  diskforecast trash <id or path>... [--yes] [--inactive-only] [--json]
  diskforecast undo [--json]
  diskforecast purge <batch> [--yes] [--json]
  diskforecast reclaim <id> [--yes] [--json]
  diskforecast capabilities [--json]
  diskforecast usage [--outside] [--json]
  diskforecast cloud-storage [--json]
  diskforecast open forecast|cleanup|system-data|settings

Commands:
  status    Free space, the forecast, and how much is safe to clear. --need 5GB checks there's
            room for 5 GB with 20 GB still free after it, and exits 3 when there isn't.
  changes   Which folders grew or shrank over the last 7 days (or --days N), and by how much.
            When free space is swinging, also which grew and shrank most from scan to scan.
  cleanup   What you can reclaim, with an ID for each item and why it's safe or worth a look.
            Any of its options returns a bounded report instead: totals for the whole list,
            the part that matched, and one page of entries (50 by default), each with a stable
            candidate ID. --summary leaves out paths, --eligible keeps only what trash can move
            now, --cursor gets the next page, and --candidate fetches entries by ID.
            --by-repository groups build and dependency folders by repository (as git
            says, not by folder name), checkout or worktree, and the folder holding it,
            with what extra checkouts repeat, paged by repository.
  scan      Measure the home folder again. --wait waits for the scan to finish. Each scan has a job
            ID: --timeout 5m waits at most that long and exits 4 if it's still going, --job <id>
            follows that scan without starting another, and --jsonl prints a JSON line as it goes.
            --cancel stops it, keeping the last complete scan. With IDs or paths from the cleanup
            list, it measures just those again, in seconds, instead of the whole home folder.
  trash     Move cleanup items (by ID) or entries (by path) to the Trash. Without --yes it
            only shows what it would move. Only what's on the cleanup list can be moved,
            and nothing is deleted: you can put it all back until you empty the Trash.
            Anything a running program is using stays; --inactive-only moves just the
            rest, like the npx packages no MCP server is running from. Nothing is quit.
            A path inside a listed build folder picks just that part, like
            ~/code/app/.next/server while the dev server keeps .next/dev.
  undo      Put back everything the last trash run moved, from here or the app.
  purge     Delete one trash batch from the Trash for good, by the batch ID trash --yes
            printed. Without --yes it only shows what it would delete. Nothing else in the
            Trash is touched, and it refuses if any item in the batch changed. Can't be undone.
  reclaim   Run the cleanup of an item whose own tool reclaims it, like pnpm store prune. Without
            --yes it only shows the command, what it needs, and what it removes and keeps. With
            --yes it runs that command (never through a shell) and measures what came back. It
            never starts Docker or anything else that isn't running.
  capabilities  The app's and this command's versions, and what they support.
  usage     What the whole disk's used space is made of, reconciled from the APFS container: other
            volumes, what was measured, and what's left unexplained, with what wasn't measured and
            why. --outside also measures /Library, Homebrew, and other places outside the home
            folder, which can take a few minutes. It only reads, and never asks for administrator access.
  cloud-storage What ~/Library/CloudStorage holds, which scans skip: which folders a provider manages,
            and what the rest store on this Mac, by app or project type. Reads only sizes and flags, so
            nothing online-only is downloaded, and never moves anything here.
  open      Show one of Disk Forecast's windows.

Exit status:
  0 when it worked, 1 for an error, 3 when status --need finds there isn't room, 4 when scan
  --timeout, --job, or --jsonl finds the scan still going when the wait runs out, or Disk Forecast busy.

Examples:
  diskforecast status --need 5GB
  diskforecast changes --days 30
  diskforecast trash xcode-derived-data package-caches --yes
"""

/// `status --need` found there isn't room. 1 is for errors.
let notEnoughRoomExitCode: Int32 = 3

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("diskforecast: \(message)\n".utf8))
    exit(1)
}

func note(_ message: String) {
    FileHandle.standardError.write(Data("\(message)\n".utf8))
}

/// Sends one request and reads the reply. Nil if the app isn't listening.
func send(_ request: CLIRequest) -> CLIResponse? {
    let socket = Darwin.socket(AF_UNIX, SOCK_STREAM, 0)
    guard socket >= 0 else { return nil }
    defer { close(socket) }
    setsockopt(socket, SOL_SOCKET, SO_NOSIGPIPE, [Int32(1)], socklen_t(MemoryLayout<Int32>.size))
    // Moving many things to the Trash can take a while, and comparing a copy of a big folder with its
    // original longer; a stuck app still can't hold this up forever.
    let trashing = (request.action == .trash || request.action == .purge) && request.confirmed == true
    // Measuring outside the home folder, or walking a big archive in cloud storage, reads a lot too.
    let slow = trashing || (request.action == .usage && request.outside == true)
        || request.action == .cloudStorage
    var timeout = timeval(tv_sec: slow ? 1_800 : 60, tv_usec: 0)
    setsockopt(socket, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
    setsockopt(socket, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
    guard var address = socketAddress() else { fail("The path to Disk Forecast's socket is too long.") }
    let size = socklen_t(MemoryLayout<sockaddr_un>.size)
    let connected = withUnsafePointer(to: &address) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(socket, $0, size) }
    }
    guard connected == 0, let body = try? CLIProtocol.encoder().encode(request) else { return nil }
    let sent = body.withUnsafeBytes { write(socket, $0.baseAddress, $0.count) }
    guard sent == body.count else { return nil }
    shutdown(socket, SHUT_WR)
    var reply = Data()
    var buffer = [UInt8](repeating: 0, count: 65_536)
    while true {
        let received = read(socket, &buffer, buffer.count)
        if received < 0, errno == EINTR { continue }
        if received <= 0 { break }
        reply.append(buffer, count: received)
    }
    return try? CLIProtocol.decoder().decode(CLIResponse.self, from: reply)
}

func socketAddress() -> sockaddr_un? {
    var address = sockaddr_un()
    address.sun_family = sa_family_t(AF_UNIX)
    let bytes = Array(CLIProtocol.socketURL.path.utf8)
    guard bytes.count < MemoryLayout.size(ofValue: address.sun_path) else { return nil }
    withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes) }
    return address
}

/// The app this command ships inside, or nil when it was built on its own.
func enclosingApp() -> URL? {
    // argv[0] is just "diskforecast" when found on the PATH, so ask for the real path.
    guard let executable = Bundle.main.executableURL?.resolvingSymlinksInPath() else { return nil }
    let app = executable.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    return app.pathExtension == "app" ? app : nil
}

/// Opens Disk Forecast in the background if needed, then sends the request.
func sendLaunchingApp(_ request: CLIRequest) -> CLIResponse {
    if let response = send(request) { return response }
    let open = Process()
    open.executableURL = URL(filePath: "/usr/bin/open")
    open.arguments = enclosingApp().map { ["-g", $0.path] } ?? ["-g", "-b", CLIProtocol.bundleIdentifier]
    open.standardError = FileHandle.nullDevice
    do {
        try open.run()
        open.waitUntilExit()
    } catch {
        fail("Couldn't open Disk Forecast: \(error.localizedDescription)")
    }
    guard open.terminationStatus == 0 else {
        fail("Couldn't find Disk Forecast. Install it with: brew install --cask coreyhaines31/tap/diskforecast")
    }
    for _ in 0..<50 {
        Thread.sleep(forTimeInterval: 0.2)
        if let response = send(request) { return response }
    }
    // Usually a copy from before 1.3 that's still running, like after `brew reinstall`.
    fail("Disk Forecast didn't answer. If you just installed or updated it, quit it from the menu bar "
        + "and open it again.")
}

/// "~/code/api" for paths in the home folder.
func shortened(_ path: String) -> String {
    let home = NSHomeDirectory()
    return path.hasPrefix(home + "/") ? "~" + path.dropFirst(home.count) : path
}

func signed(_ bytes: Int64) -> String {
    (bytes >= 0 ? "+" : "-") + Bytes.format(abs(bytes))
}

func describe(_ status: CLIStatus) -> String {
    var lines = status.lowOnSpace ? ["Low on space."] : []
    lines.append(status.freeSpaceLine)
    lines.append(status.forecast)
    lines += status.forecastEvidence?.notes ?? []
    if let low = status.notableLowToday {
        lines.append("Low today: \(Bytes.format(low)).")
    }
    if let trash = status.notableTrashBytes {
        lines.append("The Trash holds \(Bytes.format(trash)). Emptying it is the quickest way to get space back.")
    }
    if status.scanning {
        lines.append("Measuring your home folder now.")
    } else if status.safeToClearBytes > 0 {
        lines.append("Safe to clear: \(Bytes.format(status.safeToClearBytes)). See it with: diskforecast cleanup")
    }
    if let lastScan = status.lastScan, !status.scanning {
        lines.append("Last measured \(lastScan.formatted(.relative(presentation: .named))).")
    }
    return lines.joined(separator: "\n")
}

func describe(_ headroom: CLIHeadroom, scanning: Bool) -> String {
    let needed = Bytes.format(headroom.neededBytes)
    let free = Bytes.format(headroom.freeBytes)
    var lines = [headroom.hasRoom
        ? "Room for \(needed): \(free) free, so \(Bytes.format(headroom.freeBytes - headroom.neededBytes)) "
            + "is left after it."
        : "Not enough room for \(needed): \(free) free, and \(Bytes.format(headroom.marginBytes)) should "
            + "stay free. Clear \(Bytes.format(headroom.shortBytes)) first."]
    if scanning {
        lines.append("Measuring your home folder now.")
    } else if headroom.safeToClearBytes > 0 {
        lines.append("Safe to clear: \(Bytes.format(headroom.safeToClearBytes)). See it with: diskforecast cleanup")
    } else {
        lines.append("Nothing on the Safe to clear list right now.")
    }
    return lines.joined(separator: "\n")
}

func describe(_ changes: CLIChanges) -> String {
    let format = Date.FormatStyle().month(.abbreviated).day()
    var lines = ["What changed from \(changes.since.formatted(format)) to \(changes.until.formatted(format)):"]
    func add(_ folders: [CLIFolderChange], depth: Int) {
        for folder in folders {
            let name = depth == 0 ? "~/" + folder.path : (folder.path as NSString).lastPathComponent
            let note: String
            let amount: String
            if folder.listedForFirstMeasured {
                note = folder.firstMeasured ? " (first measured)" : " (first measured inside)"
                amount = Bytes.format(folder.firstMeasured ? folder.newBytes : folder.firstMeasuredBytes)
            } else {
                note = folder.oldBytes == 0 ? " (new)" : folder.newBytes == 0 ? " (gone)" : ""
                amount = signed(folder.delta)
            }
            let size = amount.padding(toLength: 9, withPad: " ", startingAt: 0)
            lines.append(String(repeating: "  ", count: depth + 1) + size + " " + name + note)
            add(folder.children, depth: depth + 1)
        }
    }
    let firstMeasured = changes.folders.filter(\.listedForFirstMeasured)
    add(changes.folders.filter { !$0.listedForFirstMeasured }, depth: 0)
    if abs(changes.outsideHomeBytes) >= 1_000_000_000 {
        let size = signed(changes.outsideHomeBytes).padding(toLength: 9, withPad: " ", startingAt: 0)
        lines.append("  \(size) Outside your home folder (System Data, other accounts, and apps)")
    }
    if lines.count == 1 { lines.append("  No folder changed by more than 500 MB.") }
    if !firstMeasured.isEmpty || lines.contains(where: { $0.contains("(first measured") }) {
        lines.append("")
        lines.append(
            "First measured: the earlier scan couldn't read these folders, for example while Full Disk Access "
                + "was off, so their size isn't counted as growth."
        )
        add(firstMeasured, depth: 0)
    }
    if let gap = changes.freeSpaceGap {
        lines.append("")
        lines.append(gap)
    }
    if let keepsChanging = changes.keepsChanging {
        lines.append("")
        lines.append(describe(keepsChanging))
    }
    return lines.joined(separator: "\n")
}

/// Free space is swinging, so the folders that grew and shrank most from one scan to the next.
func describe(_ keepsChanging: CLIKeepsChanging) -> String {
    let format = Date.FormatStyle().month(.abbreviated).day()
    let days = FolderChurns.days(from: keepsChanging.since, to: keepsChanging.until)
    var lines = ["What keeps changing from \(keepsChanging.since.formatted(format)) to "
        + "\(keepsChanging.until.formatted(format)) (free space is swinging):"]
    for folder in keepsChanging.folders.map(\.churn) {
        lines.append("  ~/\(folder.path): \(folder.summary(days: days))")
        for inner in folder.inside {
            lines.append("    \(inner.path.dropFirst(folder.path.count + 1)): \(inner.summary(days: days))")
        }
    }
    return lines.joined(separator: "\n")
}

func describe(_ items: [CLICleanupItem]) -> String {
    guard !items.isEmpty else { return "Nothing to reclaim right now." }
    var lines: [String] = []
    for (group, title) in [("safeToClear", "Safe to clear"), ("worthALook", "Worth a look")] {
        let members = items.filter { $0.group == group }
        guard !members.isEmpty else { continue }
        if !lines.isEmpty { lines.append("") }
        lines.append("\(title): \(Bytes.format(members.reduce(0) { $0 + $1.bytes }))")
        for item in members {
            lines.append("")
            lines.append("  \(item.title) · \(Bytes.format(item.bytes)) · id: \(item.id)")
            lines.append("  \(item.explanation)")
            if let tool = item.tool { lines.append("  Reclaim this with \(tool)'s own command, not the Trash.") }
            if let maintenance = item.maintenance, maintenance.kind == .toolCommand {
                lines.append(contentsOf: describe(maintenance).map { "  " + $0 })
            }
            for entry in item.entries.prefix(10) {
                let detail = entry.detail.map { " (\($0))" } ?? ""
                lines.append("    \(Bytes.format(entry.bytes).padding(toLength: 8, withPad: " ", startingAt: 0)) "
                    + shortened(entry.path) + detail)
            }
            if item.entries.count > 10 { lines.append("    …and \(item.entries.count - 10) more (see --json)") }
        }
    }
    lines.append("")
    lines.append("Move an item to the Trash with: diskforecast trash <id> --yes")
    return lines.joined(separator: "\n")
}

func describe(_ undo: CLIUndoReport) -> String {
    var lines = [undo.paths.isEmpty
        ? "Nothing was put back."
        : "Put back \(Bytes.format(undo.bytes)) where it was:"]
    lines += undo.paths.map { "  " + shortened($0) }
    if !undo.failed.isEmpty {
        lines.append("Left in the Trash (\(undo.failed.count)):")
        lines += undo.failed.map { "  \(shortened($0.path)): \($0.reason)" }
    }
    return lines.joined(separator: "\n")
}

func printJSON(_ response: CLIResponse) {
    let encoder = CLIProtocol.encoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    print((try? encoder.encode(response)).flatMap { String(bytes: $0, encoding: .utf8) } ?? "{}")
}

/// Prints the outcome, and returns false for an error.
@discardableResult
func report(_ response: CLIResponse, json asJSON: Bool) -> Bool {
    if let error = response.error {
        // A refused purge still lists why each item stopped it.
        if asJSON { printJSON(response) } else { response.purge.map { print(describe($0)) } }
        FileHandle.standardError.write(Data("diskforecast: \(error)\n".utf8))
        return false
    }
    // Anything that couldn't be moved or put back counts as a failure, so scripts notice.
    let succeeded = (response.trash?.failed.isEmpty ?? true) && (response.undo?.failed.isEmpty ?? true)
        && (response.purge?.failed.isEmpty ?? true)
    if asJSON {
        printJSON(response)
        return succeeded
    }
    response.notes.forEach(note)
    var sections: [String] = []
    if let headroom = response.headroom {
        sections.append(describe(headroom, scanning: response.status?.scanning ?? false))
    } else if let status = response.status {
        sections.append(describe(status))
    }
    if let changes = response.changes { sections.append(describe(changes)) }
    if let cleanup = response.cleanup { sections.append(describe(cleanup)) }
    sections += [response.cleanupReport.map(describe)].compactMap { $0 }
    if let trash = response.trash { sections.append(describe(trash)) }
    if let undo = response.undo { sections.append(describe(undo)) }
    sections += [response.purge.map(describe)].compactMap { $0 }
    sections += [response.usage.map(describe)].compactMap { $0 }
    sections += [response.cloudStorage.map(describe)].compactMap { $0 }
    sections += maintenanceSections(response)
    if !sections.isEmpty { print(sections.joined(separator: "\n\n")) }
    return succeeded
}

/// Polls until the scan finishes, showing progress on stderr. A scan skips folders that stall, so
/// one still running after half an hour is stuck.
func waitForScan(_ response: CLIResponse, json asJSON: Bool) -> CLIResponse {
    if !asJSON { note("Measuring your home folder. This usually takes under a minute.") }
    return follow(response, following: nil, timeout: nil, json: asJSON, jsonl: false)
}

let command: CLICommand
do {
    command = try CLIArguments.parse(Array(CommandLine.arguments.dropFirst()))
} catch {
    fail("\(error.message)\nRun diskforecast --help for usage.")
}

switch command {
case .help:
    print(usage)
case .version:
    print(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown")
case .send(let request, let json, let wait, let needBytes):
    var response = sendLaunchingApp(request)
    checkVersions(&response, for: request)
    if let needBytes, let status = response.status {
        response.headroom = CLIHeadroom(neededBytes: needBytes, status: status)
    } else if needBytes != nil, response.error == nil {
        // Never let silence read as "there is room".
        response.error = "Disk Forecast didn't send free space, so there's no telling whether there's room."
    }
    if request.action == .scan, response.error == nil {
        if wait {
            if response.scanIsRunning { response = waitForScan(response, json: json) }
        } else if !json {
            note("Measuring your home folder. Run diskforecast status to see when it's done"
                + (response.scan.map { ", or wait for it with: diskforecast scan --wait --job \($0.id)" } ?? "."))
            response.status = nil
        }
    }
    if !report(response, json: json) { exit(1) }
    if response.headroom?.hasRoom == false { exit(notEnoughRoomExitCode) }
case .watchScan(let job, let timeout, let json, let jsonl):
    watchScan(job: job, timeout: timeout, json: json, jsonl: jsonl)
}
