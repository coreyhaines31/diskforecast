import DiskForecastCore
import Foundation

// Grouping build folders by repository, kept out of CLICommands.swift so it stays within the lint limits.
extension CLICommands {
    /// `cleanup --by-repository`: the usual bounded report's totals, without a page of candidates,
    /// plus build and dependency folders grouped by repository, checkout, and workspace.
    func cleanupByRepository(_ query: CLICleanupQuery) async -> CLIResponse {
        guard let result = scan.result else {
            return CLIResponse(error: "Nothing's been measured yet. Run: diskforecast scan --wait")
        }
        var totalsQuery = query
        (totalsQuery.summaryOnly, totalsQuery.cursor, totalsQuery.limit) = (true, nil, nil)
        let report: CLICleanupReport
        do {
            report = try CLICleanupReport(
                items: scan.items, query: totalsQuery, home: scan.home, scannedAt: scan.finishedAt,
                scanning: scan.isScanning
            )
        } catch {
            return CLIResponse(error: error.message)
        }
        var listed: [String: String] = [:]
        for item in scan.items where item.action == .trash {
            for entry in item.entries where listed[entry.path] == nil {
                listed[entry.path] = CLICleanupReport.candidateID(item: item.id, path: entry.path)
            }
        }
        let (home, snapshot, found) = (scan.home, report.snapshot, listed)
        typealias Grouped = Result<CLIRepositoryReport, CLIUsageError>
        let grouped = await Task.detached(priority: .userInitiated) { () -> Grouped in
            let groups = DependencyGrouping().groups(result, openFiles: .current())
            do throws(CLIUsageError) {
                return .success(try CLIRepositoryReport(
                    groups, query: query, home: home, snapshot: snapshot, listed: found
                ))
            } catch {
                return .failure(error)
            }
        }.value
        switch grouped {
        case .success(let repositories):
            var answer = report
            answer.repositories = repositories
            return CLIResponse(cleanupReport: answer)
        case .failure(let error):
            return CLIResponse(error: error.message)
        }
    }
}
