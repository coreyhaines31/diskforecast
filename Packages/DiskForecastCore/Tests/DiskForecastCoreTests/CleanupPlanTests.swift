@testable import DiskForecastCore
import Testing

struct CleanupPlanTests {
    func item(_ id: String, bytes: Int64, group: CleanupGroup = .safeToClear,
              action: CleanupAction = .trash) -> CleanupItem {
        CleanupItem(id: id, title: id, explanation: "", group: group, action: action,
                    entries: [CleanupEntry(path: "/home/\(id)", bytes: bytes)])
    }

    func plan(_ items: [CleanupItem], trash: Int64? = 10_000_000_000) -> CleanupPlan {
        CleanupPlan(freeBytes: 80_000_000_000, capacityBytes: 500_000_000_000,
                    targetBytes: 100_000_000_000, outlook: .steady, trashBytes: trash, items: items)
    }

    @Test func personalFilesAndToolStoresStayOutOfTheBatch() {
        let result = plan([
            item("downloads", bytes: 40_000_000_000, group: .worthALook),
            item("pnpm", bytes: 30_000_000_000, group: .worthALook, action: .useTool("pnpm")),
            item("builds", bytes: 20_000_000_000)
        ])
        #expect(result.items.map(\.id) == ["builds"])
        #expect(result.tools.map(\.id) == ["pnpm"])
        #expect(result.potentialBytes == 30_000_000_000)
        #expect(result.summary.contains("after emptying Trash"))
    }

    @Test func offersAShortDeterministicPlan() {
        let result = plan((1...5).map { item("\($0)", bytes: Int64($0) * 1_000_000_000) })
        #expect(result.items.map(\.id) == ["5", "4", "3"])
        #expect(result.cleanupBytes == 12_000_000_000)
        #expect(plan([], trash: nil).trashBytes == nil)
    }

    @Test func stopsAtTrashWhenItAlreadyCoversTheTarget() {
        let result = plan([item("builds", bytes: 40_000_000_000)], trash: 25_000_000_000)
        #expect(result.items.isEmpty)
        #expect(result.potentialBytes == 25_000_000_000)
    }

    @Test func makesRoomForTheComingWeek() {
        let result = CleanupPlan(
            freeBytes: 130_000_000_000, capacityBytes: 500_000_000_000, targetBytes: 100_000_000_000,
            outlook: .filling(daysUntilFull: 26, bytesPerDay: -5e9), trashBytes: 0,
            items: [item("builds", bytes: 10_000_000_000), item("logs", bytes: 2_000_000_000)]
        )
        #expect(result.items.map(\.id) == ["builds"])
        #expect(result.remainingBytes == 0)
    }

    @Test func saysWhenTheShortPlanCannotCoverTheTarget() {
        let result = plan([item("logs", bytes: 2_000_000_000)], trash: 0)
        #expect(result.remainingBytes == 18_000_000_000)
    }
}
