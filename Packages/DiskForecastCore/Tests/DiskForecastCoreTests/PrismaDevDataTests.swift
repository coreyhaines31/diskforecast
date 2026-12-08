@testable import DiskForecastCore
import Foundation
import SQLite3
import Testing

struct PrismaDevDataTests {
    let now = Date(timeIntervalSince1970: 1_796_000_000)
    let secret = "postgres://user:hunter2@localhost/payload-text"

    /// A table shaped like Prisma Streams' `streams` table, plus its `wal` table of payloads.
    let streamsSchema = """
        CREATE TABLE streams (stream TEXT PRIMARY KEY, created_at_ms INTEGER NOT NULL,
            updated_at_ms INTEGER NOT NULL, ttl_seconds INTEGER, expires_at_ms INTEGER,
            logical_size_bytes INTEGER NOT NULL, wal_rows INTEGER NOT NULL, wal_bytes INTEGER NOT NULL);
        CREATE TABLE wal (id INTEGER PRIMARY KEY, stream TEXT NOT NULL, offset INTEGER NOT NULL,
            ts_ms INTEGER NOT NULL, payload BLOB NOT NULL, payload_len INTEGER NOT NULL);
        """

    private func service(_ name: String = "default") throws -> String {
        let folder = TestFolders.make("prisma-dev-nodejs").appending(path: "durable-streams/\(name)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.path
    }

    /// Opens (creating) a database and runs `sql`; the caller closes it.
    private func open(_ path: String, _ sql: String) throws -> OpaquePointer? {
        var connection: OpaquePointer?
        #expect(sqlite3_open(path, &connection) == SQLITE_OK)
        let result = sqlite3_exec(connection, sql, nil, nil, nil)
        try #require(result == SQLITE_OK, "\(String(cString: sqlite3_errmsg(connection)))")
        return connection
    }

    private func insertStreams(ttl: [String]) -> String {
        ttl.enumerated().map { index, ttl in
            """
            INSERT INTO streams VALUES ('user-\(index)@example.com', \(1_790_000_000_000 + index), 0, \(ttl), NULL,
                \((index + 1) * 1_000_000_000), \((index + 1) * 1_000_000), 0);
            INSERT INTO wal (stream, offset, ts_ms, payload, payload_len)
                VALUES ('user-\(index)@example.com', 0, 0, '\(secret)', 10);
            """
        }.joined()
    }

    @Test func readsALiveWALDatabaseWhoseStreamsNeverExpire() throws {
        let folder = try service()
        let database = folder + "/durable-streams.sqlite"
        // A running service: WAL mode, writes not yet checkpointed, its connection still open.
        let writer = try open(database, "PRAGMA journal_mode=WAL; PRAGMA wal_autocheckpoint=0;" + streamsSchema
            + insertStreams(ttl: ["NULL", "NULL", "NULL", "NULL"]))
        defer { sqlite3_close(writer) }

        let service = PrismaDevData.inspect(folder)
        #expect(service.name == "default")
        #expect(service.walBytes > 0 && service.databaseBytes > 0)
        guard case .streams(let streams) = service.contents else {
            Issue.record("Expected recognized streams, got \(service.contents)")
            return
        }
        #expect(streams.count == 4)
        #expect(streams.logicalBytes == 10_000_000_000)
        #expect(streams.retainedRows == 10_000_000)
        #expect(streams.withoutExpiry == 4)
        #expect(streams.freeBytes == 0)
        #expect(streams.oldest == Date(timeIntervalSince1970: 1_790_000_000))
        let detail = PrismaDevData.detail(service, now: now)
        #expect(detail.contains("4 streams, 10 GB of stream data, 10,000,000 retained rows"))
        #expect(detail.contains("none expires") && detail.contains("it's all retained data"))
        #expect(detail.contains("write-ahead log"))
        // Neither stream names nor payloads end up anywhere.
        #expect(!detail.contains("example.com") && !detail.contains("hunter2"))
        // Reading it changed nothing: the service's rows are all still there.
        let rows = ReadOnlySQLite.rows(at: database, query: "SELECT COUNT(*) FROM wal")
        #expect(rows.first?.first == "4")
    }

    @Test func tellsEmptySpaceApartFromRetainedData() throws {
        let folder = try service("shop")
        let database = folder + "/durable-streams.sqlite"
        let filler = (0..<200).map { _ in "INSERT INTO filler VALUES (zeroblob(8192));" }.joined()
        let connection = try open(database, streamsSchema + insertStreams(ttl: ["3600", "NULL"])
            + "CREATE TABLE filler (data BLOB);" + filler + "DROP TABLE filler;")
        sqlite3_close(connection)

        let service = PrismaDevData.inspect(folder)
        guard case .streams(let streams) = service.contents else {
            Issue.record("Expected recognized streams, got \(service.contents)")
            return
        }
        #expect(streams.freeBytes > 1_000_000)
        #expect(streams.withoutExpiry == 1)
        let detail = PrismaDevData.detail(service, now: now)
        #expect(detail.contains("is empty space only compacting returns"))
        #expect(detail.contains("1 of them never expire"))
    }

    @Test func leavesUnknownLayoutsAndEmptyFoldersForReview() throws {
        let unknown = try service("other")
        sqlite3_close(try open(unknown + "/data.db", "CREATE TABLE streams (id INTEGER, payload BLOB);"))
        let inspected = PrismaDevData.inspect(unknown)
        #expect(inspected.contents == .unknown)
        #expect(PrismaDevData.detail(inspected, now: now).contains("not recognized"))

        let empty = try service("empty")
        try Data("{}".utf8).write(to: URL(filePath: empty + "/config.json"))
        let nothing = PrismaDevData.inspect(empty)
        #expect(nothing.contents == .noDatabase && nothing.databaseBytes == 0)
        #expect(PrismaDevData.detail(nothing, now: now).contains("No database found"))
    }

    @Test func saysWhenARunningServiceHasItOpen() throws {
        let service = PrismaDevService(name: "default", folder: "/x", databaseBytes: 5_000_000)
        #expect(PrismaDevData.detail(service, now: now, inUseBy: "node").contains("in use by node now"))
        #expect(PrismaDevData.reclaimNote.contains("VACUUM") && PrismaDevData.reclaimNote.contains("don't add --force"))
    }

    @Test func cleanupListsEachServiceForPrismaNotTheTrash() async throws {
        let base = TestFolders.make("PrismaHome")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        let home = URL(filePath: Trasher.resolved(base.path))
        let support = home.appending(path: "Library/Application Support/prisma-dev-nodejs")
        let folder = support.appending(path: "durable-streams/default")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(count: 2_000_000).write(to: support.appending(path: "other-data.bin"))
        let connection = try open(folder.path + "/durable-streams.sqlite", streamsSchema + insertStreams(ttl: ["NULL"])
            + "INSERT INTO wal (stream, offset, ts_ms, payload, payload_len) VALUES ('s', 1, 0, zeroblob(3000000), 1);")
        sqlite3_close(connection)

        let scan = await DiskScanner(options: .init(root: home)).scan()
        let items = CleanupCatalog(home: home.path, now: now).items(from: scan)
        let prisma = try #require(items.first { $0.id == "prisma-dev-data" })
        #expect(prisma.action == .useTool("prisma") && prisma.group == .worthALook)
        // The service's folder, never the whole Prisma support folder.
        #expect(prisma.entries.map(\.path) == [folder.path])
        #expect(prisma.entries.first?.name == "Prisma dev: default")
        #expect(prisma.entries.first?.detail?.contains("1 stream,") == true)
        #expect(items.allSatisfy { item in item.entries.allSatisfy { $0.path != support.path } })

        let maintenance = CLIMaintenance(prisma)
        #expect(maintenance.tool == "prisma" && maintenance.inspect == ["npx", "prisma", "dev", "ls"])
        // Nothing Disk Forecast would run itself: prisma asks before removing data.
        #expect(maintenance.operation == nil && maintenance.reclaim.estimate == .unknown)
    }
}
