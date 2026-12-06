import Foundation

enum MaintenancePreferences {
    static let headroomEnabledKey = "maintenanceHeadroomEnabled"
    static let targetGBKey = "maintenanceTargetGB"
    static let trashEnabledKey = "maintenanceTrashEnabled"
    static let trashGBKey = "maintenanceTrashGB"
    static let weeklyEnabledKey = "maintenanceWeeklyEnabled"
    static let automaticEnabledKey = "maintenanceAutomaticEnabled"
    static let categoriesKey = "maintenanceCategories"
    static let idleDaysKey = "maintenanceIdleDays"
    static let lastRunKey = "maintenanceLastRun"
    static let reminderStateKey = "maintenanceReminderState"

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            headroomEnabledKey: true, targetGBKey: 50, trashEnabledKey: true, trashGBKey: 10,
            weeklyEnabledKey: true, automaticEnabledKey: false, categoriesKey: [String](), idleDaysKey: 7
        ])
    }

    static var targetBytes: Int64 {
        Int64(max(5, min(1_000, UserDefaults.standard.integer(forKey: targetGBKey)))) * 1_000_000_000
    }
    static var trashThreshold: Int64? {
        guard UserDefaults.standard.bool(forKey: trashEnabledKey) else { return nil }
        return Int64(max(1, min(1_000, UserDefaults.standard.integer(forKey: trashGBKey)))) * 1_000_000_000
    }
    static var selectedCategories: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: categoriesKey) ?? [])
    }
    static var idleDays: Int { max(7, min(90, UserDefaults.standard.integer(forKey: idleDaysKey))) }
}
