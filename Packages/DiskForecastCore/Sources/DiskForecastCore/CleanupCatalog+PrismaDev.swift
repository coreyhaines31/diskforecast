import Foundation

extension CleanupCatalog {
    /// Each local Prisma development service's folder, never the Prisma support folder itself.
    /// They hold database state, so prisma's own commands reclaim them, not the Trash.
    func prismaDevServices(_ scan: ScanResult) -> [Candidate] {
        let services = children(of: PrismaDevData.servicesFolder, in: scan) { $0.hasPrefix(".") }
        guard !services.isEmpty else { return [] }
        let openFiles = OpenFiles.current()
        return services.map { candidate in
            let service = PrismaDevData.inspect(candidate.path)
            let detail = PrismaDevData.detail(service, now: now, inUseBy: openFiles.user(of: candidate.path))
            return Candidate(path: candidate.path, detail: detail, name: "Prisma dev: \(service.name)")
        }
    }
}
