import SwiftUI
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Ẩn / khoá / hẹn giờ ẩn app khác bằng API Screen Time của Apple.
@MainActor
final class AppLockManager: ObservableObject {
    private let store = ManagedSettingsStore()
    private let center = DeviceActivityCenter()
    private let d = Shared.defaults
    private var loading = true

    @Published var hideSelection = FamilyActivitySelection() { didSet { save(); apply() } }
    @Published var lockSelection = FamilyActivitySelection() { didSet { save(); apply() } }
    @Published var hidingOn = false { didSet { save(); apply() } }
    @Published var lockingOn = false { didSet { save(); apply() } }
    @Published var authorized = AuthorizationCenter.shared.authorizationStatus == .approved

    @Published var dailyOn = false
    @Published var dailyStart = AppLockManager.time(22, 0)
    @Published var dailyEnd = AppLockManager.time(7, 0)
    @Published var timerEnd: Date?
    @Published var scheduleError: String?

    init() {
        hideSelection = Shared.selection("hideSel")
        lockSelection = Shared.selection("lockSel")
        hidingOn = d.bool(forKey: "hidingOn")
        lockingOn = d.bool(forKey: "lockingOn")
        dailyOn = d.bool(forKey: "dailyOn")
        if let s = d.object(forKey: "dailyStart") as? Date { dailyStart = s }
        if let e = d.object(forKey: "dailyEnd") as? Date { dailyEnd = e }
        if let t = d.object(forKey: "timerEnd") as? Date, t > Date() { timerEnd = t }
        loading = false
        apply()
    }

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch { print("Screen Time auth error:", error) }
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
    }

    func apply() {
        guard !loading else { return }
        // ẨN: app biến khỏi màn hình chính và Thư viện ứng dụng
        store.application.blockedApplications = hidingOn
            ? Set(hideSelection.applicationTokens.map { Application(token: $0) }) : nil
        // KHOÁ: mở app sẽ gặp màn hình chặn
        if lockingOn {
            store.shield.applications = lockSelection.applicationTokens.isEmpty ? nil : lockSelection.applicationTokens
            store.shield.applicationCategories = lockSelection.categoryTokens.isEmpty
                ? nil : .specific(lockSelection.categoryTokens)
        } else {
            store.shield.applications = nil
            store.shield.applicationCategories = nil
        }
        let inDaily = dailyOn && isInsideDaily()
        d.set(inDaily, forKey: "dailyActiveNow")
        if timerEnd != nil || inDaily { Shared.setScheduledHide(true) }
    }

    // MARK: - Hẹn giờ

    /// Ẩn ngay trong `minutes` phút rồi tự hiện lại (tối thiểu 15 phút theo giới hạn của iOS).
    func startTimer(minutes: Int) {
        let now = Date()
        let end = now.addingTimeInterval(TimeInterval(max(minutes, 15) * 60))
        let comps: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        do {
            center.stopMonitoring([.timer])
            try center.startMonitoring(.timer, during: DeviceActivitySchedule(
                intervalStart: Calendar.current.dateComponents(comps, from: now),
                intervalEnd: Calendar.current.dateComponents(comps, from: end),
                repeats: false))
            Shared.setScheduledHide(true)
            timerEnd = end
            d.set(end, forKey: "timerEnd")
            scheduleError = nil
        } catch { scheduleError = "Không đặt được hẹn giờ: \(error.localizedDescription)" }
    }

    func stopTimer() {
        center.stopMonitoring([.timer])
        timerEnd = nil
        d.removeObject(forKey: "timerEnd")
        if !(dailyOn && isInsideDaily()) { Shared.setScheduledHide(false) }
    }

    /// Lịch hằng ngày, ví dụ 22:00 → 07:00 (qua nửa đêm vẫn được).
    func saveDaily() {
        d.set(dailyOn, forKey: "dailyOn")
        d.set(dailyStart, forKey: "dailyStart")
        d.set(dailyEnd, forKey: "dailyEnd")
        center.stopMonitoring([.daily])
        guard dailyOn else {
            d.set(false, forKey: "dailyActiveNow")
            if timerEnd == nil { Shared.setScheduledHide(false) }
            return
        }
        let cal = Calendar.current
        do {
            try center.startMonitoring(.daily, during: DeviceActivitySchedule(
                intervalStart: cal.dateComponents([.hour, .minute], from: dailyStart),
                intervalEnd: cal.dateComponents([.hour, .minute], from: dailyEnd),
                repeats: true))
            let inDaily = isInsideDaily()
            d.set(inDaily, forKey: "dailyActiveNow")
            Shared.setScheduledHide(inDaily || timerEnd != nil)
            scheduleError = nil
        } catch { scheduleError = "Không đặt được lịch: \(error.localizedDescription)" }
    }

    private func isInsideDaily() -> Bool {
        let cal = Calendar.current
        func mins(_ x: Date) -> Int { cal.component(.hour, from: x) * 60 + cal.component(.minute, from: x) }
        let n = mins(Date()), s = mins(dailyStart), e = mins(dailyEnd)
        return s <= e ? (n >= s && n < e) : (n >= s || n < e)
    }

    private func save() {
        guard !loading else { return }
        Shared.save(hideSelection, "hideSel")
        Shared.save(lockSelection, "lockSel")
        d.set(hidingOn, forKey: "hidingOn")
        d.set(lockingOn, forKey: "lockingOn")
    }

    private static func time(_ h: Int, _ m: Int) -> Date {
        Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }
}
