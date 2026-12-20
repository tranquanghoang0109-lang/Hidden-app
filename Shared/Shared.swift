import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Dữ liệu dùng chung giữa app và phần mở rộng hẹn giờ.
enum Shared {
    static let groupID = "group.com.hoang.calculator.pro"
    static var defaults: UserDefaults { UserDefaults(suiteName: groupID) ?? .standard }

    /// Kho riêng cho ẩn theo hẹn giờ, tách khỏi công tắc ẩn thủ công.
    static let scheduleStore = ManagedSettingsStore(named: ManagedSettingsStore.Name("schedule"))

    static func selection(_ key: String) -> FamilyActivitySelection {
        guard let d = defaults.data(forKey: key),
              let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: d) else { return FamilyActivitySelection() }
        return s
    }

    static func save(_ s: FamilyActivitySelection, _ key: String) {
        defaults.set(try? JSONEncoder().encode(s), forKey: key)
    }

    /// Bật/tắt ẩn theo hẹn giờ (gọi từ app và từ phần mở rộng).
    static func setScheduledHide(_ on: Bool) {
        let apps = selection("hideSel").applicationTokens
        scheduleStore.application.blockedApplications = on && !apps.isEmpty
            ? Set(apps.map { Application(token: $0) }) : nil
    }
}

extension DeviceActivityName {
    static let daily = Self("hide.daily")
    static let timer = Self("hide.timer")
}
