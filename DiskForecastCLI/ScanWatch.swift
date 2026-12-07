import DiskForecastCore
import Foundation

/// `scan --timeout` ran out with the scan still going, or Disk Forecast was busy: try again later.
let stillRunningExitCode: Int32 = 4

/// `scan --timeout`, `--job`, and `--jsonl`: starts a scan, or follows one without starting another,
/// and waits at most `timeout` seconds.
func watchScan(job id: String?, timeout: TimeInterval?, json: Bool, jsonl: Bool) -> Never {
    var response = sendLaunchingApp(CLIRequest(action: id == nil ? .scan : .status))
    if id == nil, !json, !jsonl, timeout != 0, response.scanIsRunning {
        note("Measuring your home folder. This usually takes under a minute.")
    }
    response = follow(response, following: id, timeout: timeout, json: json || jsonl, jsonl: jsonl)
    if jsonl {
        printLine(.result(response))
        if let error = response.error { FileHandle.standardError.write(Data("diskforecast: \(error)\n".utf8)) }
    } else {
        if !json, let job = response.scan { note(describe(job)) }
        report(response, json: json)
    }
    if response.error != nil { exit(response.busy == true ? stillRunningExitCode : 1) }
    exit(response.timedOut == true ? stillRunningExitCode : 0)
}

/// Polls until the scan finishes or `timeout` runs out, reporting progress along the way: a JSON
/// line every couple of seconds for `jsonl`, a line on stderr every 15 seconds for people. A nil
/// timeout waits the usual half hour and fails after it, as `scan --wait` always has.
func follow(
    _ start: CLIResponse, following id: String?, timeout: TimeInterval?, json: Bool, jsonl: Bool
) -> CLIResponse {
    var response = start
    let deadline = Date().addingTimeInterval(timeout ?? 30 * 60)
    var reported: CLIScanJob?
    var reportedAt: Date?
    while response.scanIsRunning {
        let now = Date()
        let interval: TimeInterval = jsonl ? 2 : 15
        if ScanWait.shouldReport(response.scan, after: reported, reportedAt: reportedAt, now: now, interval: interval) {
            if jsonl {
                printLine(.progress(response.scan))
            } else if !json, reportedAt != nil, let job = response.scan {
                note(describe(job))
            }
            reported = response.scan
            reportedAt = now
        }
        guard now < deadline else {
            guard timeout != nil else {
                fail("The scan is still running after 30 minutes. Check Disk Forecast's menu.")
            }
            response.timedOut = true
            response.notes.append(response.scan.map {
                "Still measuring. Pick up where this left off with: diskforecast scan --wait --job \($0.id)"
            } ?? "Still measuring. Check again with: diskforecast status")
            break
        }
        Thread.sleep(forTimeInterval: min(1, deadline.timeIntervalSince(now)))
        guard let next = send(CLIRequest(action: .status)) else {
            fail("Disk Forecast stopped answering during the scan.")
        }
        response = next
    }
    if let id, let note = ScanWait.note(following: id, found: response.scan) { response.notes.append(note) }
    return response
}

/// Prints one JSON object on its own line, right away, so a reader of the pipe sees it as it happens.
func printLine(_ event: CLIScanEvent) {
    guard let data = try? CLIProtocol.encoder().encode(event) else { return }
    FileHandle.standardOutput.write(data + Data("\n".utf8))
}

/// "Scan 3f2a9c1e: measuring, 1,204,311 files and 212 GB so far, 1m 4s in. Last progress 0s ago."
func describe(_ job: CLIScanJob) -> String {
    let elapsed = duration(job.elapsedSeconds)
    switch job.phase {
    case .measuring, .listing:
        let quiet = duration(max(0, Date().timeIntervalSince(job.lastProgressAt)))
        return "Scan \(job.id): \(job.phase.rawValue), \(job.files.formatted()) files and "
            + "\(Bytes.format(job.bytes)) so far, \(elapsed) in. Last progress \(quiet) ago."
    case .done: return "Scan \(job.id): done in \(elapsed)."
    case .cancelled: return "Scan \(job.id): cancelled after \(elapsed)."
    }
}

func duration(_ seconds: Double) -> String {
    let whole = Int(seconds.rounded())
    return whole < 60 ? "\(whole)s" : "\(whole / 60)m \(whole % 60)s"
}
