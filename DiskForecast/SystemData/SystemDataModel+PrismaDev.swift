import DiskForecastCore
import Foundation

extension SystemDataModel {
    /// Local Prisma development services' databases, explained. Read-only: Prisma's own CLI removes
    /// a service's data, after asking, so nothing here runs it.
    func prismaDevRow() async -> SystemDataRow? {
        let folder = URL.homeDirectory.appending(path: PrismaDevData.servicesFolder).path(percentEncoded: false)
        let details = await Task.detached(priority: .utility) { () -> (bytes: Int64, lines: [String]) in
            let names = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [])
                .filter { !$0.hasPrefix(".") }.sorted()
            let services = names.map { PrismaDevData.inspect(folder + "/" + $0) }
            guard !services.isEmpty else { return (0, []) }
            let openFiles = OpenFiles.current()
            let lines = services.map { service in
                "\(service.name): "
                    + PrismaDevData.detail(service, now: Date(), inUseBy: openFiles.user(of: service.folder))
            }
            return (services.reduce(0) { $0 + $1.databaseBytes + $1.walBytes }, lines)
        }.value
        guard !details.lines.isEmpty else { return nil }
        return SystemDataRow(
            id: "prisma-dev", title: "Prisma development databases",
            explanation: PrismaDevData.reclaimNote, bytes: details.bytes, details: details.lines
        )
    }
}
