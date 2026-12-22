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

    /// Hẹn giờ và lịch hằng ngày đang lưu
    static var schedule: HideSchedule {
        let d = defaults
        var s = HideSchedule()
        s.timerEnd = d.object(forKey: "timerEnd") as? Date
        // "dailyScheduled" chỉ bật khi iOS đã nhận lịch, để không ẩn mà không có ai gỡ
        s.dailyOn = d.bool(forKey: "dailyOn") && d.bool(forKey: "dailyScheduled")
        if let m = d.object(forKey: "dailyStartMin") as? Int { s.dailyStart = m }
        if let m = d.object(forKey: "dailyEndMin") as? Int { s.dailyEnd = m }
        return s
    }

    /// Tính lại và bật/tắt ẩn theo thời gian (gọi từ app và từ phần mở rộng).
    static func refreshScheduledHide(at date: Date = Date()) {
        setScheduledHide(schedule.shouldHide(at: date))
    }

    private static func setScheduledHide(_ on: Bool) {
        let apps = selection("hideSel").applicationTokens
        scheduleStore.application.blockedApplications = on && !apps.isEmpty
            ? Set(apps.map { Application(token: $0) }) : nil
    }
}

extension DeviceActivityName {
    static let daily = Self("hide.daily")
    static let timer = Self("hide.timer")
}
