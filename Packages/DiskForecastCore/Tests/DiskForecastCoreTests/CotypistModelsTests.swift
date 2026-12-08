import Darwin
@testable import DiskForecastCore
import Foundation
import Testing

struct CotypistModelsTests {
    let home: String
    let support = "Library/Application Support/app.cotypist.Cotypist/"

    init() throws {
        let base = TestFolders.make("DiskForecastCotypist")
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        home = Trasher.resolved(base.path)
    }

    private func write(_ relativePath: String, bytes: Int) throws {
        let url = URL(filePath: home + "/" + relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var data = Data(count: bytes)
        data.withUnsafeMutableBytes { arc4random_buf($0.baseAddress, bytes) }
        try data.write(to: url)
    }

    private func item() async -> CleanupItem? {
        let scan = await DiskScanner(options: .init(root: URL(filePath: home))).scan()
        return CleanupCatalog(home: home).items(from: scan).first { $0.id == "cotypist-models" }
    }

    @Test func listsEachModelByNameAndLeavesEverythingElse() async throws {
        try write(support + "Models/qwen2.5-3b-instruct-q4_k_m.gguf", bytes: 3_000_000)
        try write(support + "Models/Llama-3.2-1B.Q8_0.GGUF", bytes: 2_000_000)
        try write(support + "Models/gemma-2-2b.gguf", bytes: 1_500_000)
        // Beside the models, and elsewhere in Cotypist's folder: none of it is a model.
        try write(support + "Models/manifest.json", bytes: 1_200_000)
        try write(support + "Models/gemma-2-2b.gguf.partial", bytes: 1_200_000)
        try write(support + "Models/.hidden.gguf", bytes: 1_200_000)
        try write(support + "Models/folder.gguf/inside.bin", bytes: 1_200_000)
        try write(support + "settings.json", bytes: 1_200_000)
        try write(support + "History/history.sqlite", bytes: 1_200_000)

        let item = try #require(await item())
        #expect(item.group == .worthALook)
        #expect(item.action == .trash)
        #expect(item.entries.map(\.name) == ["qwen2.5-3b-instruct-q4_k_m", "Llama-3.2-1B.Q8_0", "gemma-2-2b"])
        #expect(item.entries.allSatisfy { $0.detail == nil })
        let models = home + "/" + support + "Models/"
        #expect(item.entries.map(\.path) == [
            models + "qwen2.5-3b-instruct-q4_k_m.gguf", models + "Llama-3.2-1B.Q8_0.GGUF", models + "gemma-2-2b.gguf"
        ])
        #expect(item.entries.first.map { $0.bytes >= 3_000_000 && $0.bytes < 3_200_000 } == true)
    }

    @Test func listsNothingWithoutAModelsFolder() async throws {
        try write(support + "settings.json", bytes: 2_000_000)
        try write(support + "History/history.sqlite", bytes: 2_000_000)
        #expect(await item() == nil)
    }

    @Test func holdsBackAModelCotypistHasLoaded() async throws {
        try write(support + "Models/loaded.gguf", bytes: 2_000_000)
        try write(support + "Models/other.gguf", bytes: 2_000_000)
        let entries = try #require(await item()).entries
        let loaded = home + "/" + support + "Models/loaded.gguf"
        let openFiles = OpenFiles(programs: [
            OpenFiles.Program(name: "Cotypist", paths: ["/Applications/Cotypist.app/Contents/MacOS/Cotypist", loaded])
        ])
        let use = ActiveUse.check(entries, openFiles: openFiles, home: home)
        #expect(use.blocked.map(\.path) == [loaded])
        #expect(use.blocked.first?.programs.map(\.name) == ["Cotypist"])
        #expect(use.eligible.map(\.path) == [home + "/" + support + "Models/other.gguf"])
    }

    @Test func saysWhenAModelSharesItsStorage() async throws {
        let models = home + "/" + support + "Models/"
        try write(support + "Models/plain.gguf", bytes: 2_000_000)
        try write(support + "Models/linked.gguf", bytes: 2_000_000)
        try write(support + "Models/cloned.gguf", bytes: 2_000_000)
        // The other copies sit outside the scanned folder, so the scan counts each model once, here.
        let elsewhere = TestFolders.make("DiskForecastCotypistCopies")
        try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: true)
        #expect(link(models + "linked.gguf", elsewhere.path + "/linked.gguf") == 0)
        #expect(clonefile(models + "cloned.gguf", elsewhere.path + "/cloned.gguf", 0) == 0)

        let entries = try #require(await item()).entries
        let details = Dictionary(uniqueKeysWithValues: entries.map { ($0.name, $0.detail) })
        #expect(details["plain"] == .some(nil))
        #expect(details["linked"] == CleanupCatalog.sharedStorageNote)
        #expect(details["cloned"] == CleanupCatalog.sharedStorageNote)
    }
}
