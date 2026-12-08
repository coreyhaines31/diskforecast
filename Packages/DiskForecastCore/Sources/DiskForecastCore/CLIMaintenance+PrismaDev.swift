import Foundation

extension CLIMaintenance {
    /// Prisma development data is database state. Its own CLI removes it, after asking, and refuses
    /// while the service runs; Disk Forecast runs nothing for it and never compacts it.
    static func prismaDev(bytes: Int64) -> CLIMaintenance {
        CLIMaintenance(
            kind: .toolCommand, tool: "prisma",
            prerequisites: [CLIPrerequisite(kind: .executable, name: "prisma", detail: "prisma is installed.")],
            inspect: ["npx", "prisma", "dev", "ls"],
            reclaim: .unknown(bytes, note: PrismaDevData.reclaimNote)
        )
    }
}
