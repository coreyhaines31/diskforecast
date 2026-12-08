import Foundation

/// What a local Prisma development service (`prisma dev`) keeps in
/// `~/Library/Application Support/prisma-dev-nodejs/durable-streams/<service>/`: a SQLite database
/// of retained stream data, which is database state, not a cache. Only the metadata of a database
/// laid out the way Prisma Streams lays it out is read, opened read-only, a handful of bounded
/// queries; stream names, payloads, and credentials never are. Nothing here writes, compacts, or
/// removes anything.
public enum PrismaDevData {
    /// Where the services' folders are, under the home folder.
    public static let servicesFolder = "Library/Application Support/prisma-dev-nodejs/durable-streams"

    /// How the space comes back, in the order it has to happen.
    public static let reclaimNote = "This is database state, not a cache: deleting it loses the service's data. "
        + "Stop the service with prisma dev stop <name>, then prisma dev rm <name> removes its data after asking; "
        + "it refuses while the service runs, so don't add --force. prisma dev ls lists the services. Shortening "
        + "a stream's retention or deleting streams frees rows, not disk space: SQLite keeps the space until the "
        + "database is compacted (VACUUM), a separate step that needs about the database's size free again. "
        + "Disk Forecast never compacts or deletes it, and never the whole prisma-dev-nodejs folder."

    /// The database file names Prisma Streams uses, most likely first.
    static let databaseNames = ["durable-streams.sqlite", "wal.sqlite"]
    /// Columns a recognized `streams` table has. All metadata; none holds payload.
    static let streamColumns: Set<String> = [
        "stream", "created_at_ms", "ttl_seconds", "expires_at_ms", "logical_size_bytes", "wal_rows"
    ]

    /// Reads what's in one service's folder. Only the folder itself is listed, not anything below it.
    public static func inspect(_ folder: String) -> PrismaDevService {
        var service = PrismaDevService(name: (folder as NSString).lastPathComponent, folder: folder)
        guard let database = database(in: folder) else { return service }
        service.databaseBytes = allocated(database) ?? 0
        service.walBytes = allocated(database + "-wal") ?? 0
        service.lastWritten = [database, database + "-wal"].compactMap(modified).max()
        service.contents = streams(database).map(PrismaDevService.Contents.streams) ?? .unknown
        return service
    }

    static func database(in folder: String) -> String? {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
        let known = databaseNames.first(where: names.contains)
        let other = names.sorted().first { ["sqlite", "sqlite3", "db"].contains(($0 as NSString).pathExtension) }
        return (known ?? other).map { folder + "/" + $0 }
    }

    /// The streams' metadata, or nil when the database isn't one Prisma Streams laid out.
    static func streams(_ database: String) -> PrismaDevService.Streams? {
        let columns = ReadOnlySQLite.rows(at: database, query: "SELECT name FROM pragma_table_info('streams')")
        guard streamColumns.isSubset(of: Set(columns.compactMap { $0.first ?? nil })) else { return nil }
        // One row per stream, metadata only: never the wal table, where payloads are.
        let query = """
            SELECT COUNT(*), TOTAL(logical_size_bytes), TOTAL(wal_rows),
                   TOTAL(ttl_seconds IS NULL AND expires_at_ms IS NULL), MIN(created_at_ms)
            FROM streams
            """
        guard let row = ReadOnlySQLite.rows(at: database, query: query).first, row.count == 5 else { return nil }
        let number = { (index: Int) in row[index].flatMap(Double.init) ?? 0 }
        let pragma = { (name: String) in
            ReadOnlySQLite.rows(at: database, query: "PRAGMA \(name)").first?.first.flatMap { $0 }
                .flatMap { Int64($0) } ?? 0
        }
        let pageSize = pragma("page_size")
        let freePages = pragma("freelist_count")
        return PrismaDevService.Streams(
            count: Int(number(0)), logicalBytes: Int64(number(1)), retainedRows: Int64(number(2)),
            withoutExpiry: Int(number(3)),
            oldest: row[4].flatMap(Double.init).map { Date(timeIntervalSince1970: $0 / 1_000) },
            freeBytes: pageSize * freePages
        )
    }

    /// What the cleanup list says about a service, without naming any stream.
    public static func detail(_ service: PrismaDevService, now: Date, inUseBy program: String? = nil) -> String {
        var parts: [String] = []
        if service.databaseBytes > 0 {
            parts.append("Database \(Bytes.format(service.databaseBytes))"
                + (service.walBytes > 0 ? " + \(Bytes.format(service.walBytes)) write-ahead log" : ""))
        }
        switch service.contents {
        case .noDatabase:
            parts.append("No database found; look inside before removing anything")
        case .unknown:
            parts.append("Database layout not recognized, so only its size is shown; review it yourself")
        case .streams(let streams):
            parts.append("\(streams.count) stream\(streams.count == 1 ? "" : "s"), "
                + "\(Bytes.format(streams.logicalBytes)) of stream data, "
                + "\(streams.retainedRows.formatted()) retained rows")
            parts.append(expiry(streams))
            parts.append(streams.freeBytes > 0
                ? "\(Bytes.format(streams.freeBytes)) is empty space only compacting returns"
                : "no empty space inside: it's all retained data")
        }
        if let program {
            parts.append("in use by \(program) now: stop the service first")
        } else if let written = service.lastWritten {
            parts.append("last written \(Age.phrase(from: written, to: now))")
        }
        return parts.joined(separator: " · ")
    }

    static func expiry(_ streams: PrismaDevService.Streams) -> String {
        switch streams.withoutExpiry {
        case 0: "every stream has a TTL or expiry"
        case streams.count: streams.count == 1 ? "it never expires" : "none expires"
        default: "\(streams.withoutExpiry) of them never expire"
        }
    }

    private static func allocated(_ path: String) -> Int64? {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        return Int64(info.st_blocks) * 512
    }

    private static func modified(_ path: String) -> Date? {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(info.st_mtimespec.tv_sec))
    }
}

/// One local Prisma development service's folder, as `PrismaDevData.inspect` found it.
public struct PrismaDevService: Sendable, Equatable {
    public enum Contents: Sendable, Equatable {
        /// No SQLite database in the folder.
        case noDatabase
        /// A database that isn't laid out the way Prisma Streams lays it out, or that couldn't
        /// be read. Review only.
        case unknown
        case streams(Streams)
    }

    public struct Streams: Sendable, Equatable {
        public var count: Int
        /// Payload bytes the streams hold, by Prisma Streams' own count.
        public var logicalBytes: Int64
        /// Rows still kept in the database's own write-ahead table.
        public var retainedRows: Int64
        /// Streams with neither a TTL nor an expiry time, kept until something deletes them.
        public var withoutExpiry: Int
        public var oldest: Date?
        /// Space inside the database file that holds nothing: what compacting it would return.
        public var freeBytes: Int64
    }

    public let name: String
    public let folder: String
    /// The database file, by allocated size.
    public var databaseBytes: Int64 = 0
    /// SQLite's `-wal` file beside it, which a running service writes first.
    public var walBytes: Int64 = 0
    public var lastWritten: Date?
    public var contents: Contents = .noDatabase
}
