import SwiftUI
import Combine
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
        // includeEntireCategory: tick cả một nhóm (vd "Mạng xã hội") thì iOS trả về từng app trong nhóm.
        // Thiếu cờ này thì danh sách app rỗng và không có gì bị ẩn.
        let saved = Shared.selection("hideSel")
        var sel = FamilyActivitySelection(includeEntireCategory: true)
        sel.applicationTokens = saved.applicationTokens
        sel.categoryTokens = saved.categoryTokens
        sel.webDomainTokens = saved.webDomainTokens
        hideSelection = sel
        lockSelection = Shared.selection("lockSel")
        hidingOn = d.bool(forKey: "hidingOn")
        lockingOn = d.bool(forKey: "lockingOn")
        dailyOn = d.bool(forKey: "dailyOn")
        if let m = d.object(forKey: "dailyStartMin") as? Int, let e = d.object(forKey: "dailyEndMin") as? Int {
            dailyStart = Self.time(m / 60, m % 60)
            dailyEnd = Self.time(e / 60, e % 60)
        } else {
            // Dữ liệu của bản cũ: chuyển sang cách lưu mới
            if let s = d.object(forKey: "dailyStart") as? Date { dailyStart = s }
            if let e = d.object(forKey: "dailyEnd") as? Date { dailyEnd = e }
            saveDailyTimes()
            d.set(dailyOn && center.activities.contains(.daily), forKey: "dailyScheduled")
        }
        if let t = d.object(forKey: "timerEnd") as? Date, t > Date() { timerEnd = t }
        loading = false
        apply()
        // Lúc app vừa mở, iOS có thể chưa kịp báo quyền Screen Time (tạm báo "chưa cấp").
        // Theo dõi liên tục để các công tắc không bị khoá mờ nhầm.
        AuthorizationCenter.shared.$authorizationStatus
            .map { $0 == .approved }
            .receive(on: DispatchQueue.main)
            .assign(to: &$authorized)
    }

    /// Đọc lại quyền Screen Time (gọi mỗi khi mở tab Ẩn app)
    func refreshAuthorization() {
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
    }

    /// Hiện lại TẤT CẢ app đang bị ẩn: tắt ẩn thủ công, huỷ hẹn giờ, tắt lịch hằng ngày,
    /// tắt các quy tắc "Ẩn" theo vị trí, và xoá danh sách ẩn ở mọi kho cài đặt.
    /// (Các app đang KHOÁ vẫn giữ nguyên.)
    func unhideAll() {
        hidingOn = false
        stopTimer()
        if dailyOn { dailyOn = false; saveDaily() }
        LocationRules.shared.disableHideRules()
        store.application.blockedApplications = nil
        Shared.scheduleStore.application.blockedApplications = nil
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
        refreshSchedule()
    }

    // MARK: - Hẹn giờ

    /// Tính lại phần ẩn theo thời gian. Gọi khi mở app, khi app quay lại màn hình và định kỳ
    /// lúc đang xem tab Ẩn app, để hết giờ là hiện lại kể cả khi iOS không gọi phần mở rộng.
    func refreshSchedule() {
        if let t = timerEnd, t <= Date() {
            timerEnd = nil
            d.removeObject(forKey: "timerEnd")
        }
        // iOS đôi khi làm mất lịch đã đăng ký (cài lại app, tắt rồi cấp lại quyền): đăng ký lại
        if dailyOn, authorized, scheduleError == nil, !center.activities.contains(.daily) {
            saveDaily()
        }
        Shared.refreshScheduledHide()
    }

    /// Ẩn ngay trong `minutes` phút rồi tự hiện lại (tối thiểu 15 phút theo giới hạn của iOS).
    func startTimer(minutes: Int) {
        let now = Date()
        let end = now.addingTimeInterval(TimeInterval(max(minutes, HideSchedule.minimumMinutes) * 60))
        let comps: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        center.stopMonitoring([.timer])
        // Lưu TRƯỚC khi đăng ký: iOS gọi phần mở rộng ngay lập tức và nó đọc giá trị này
        d.set(end, forKey: "timerEnd")
        do {
            // Dư 5 giây để iOS không báo "ngắn hơn 15 phút" khi chọn đúng 15 phút
            try center.startMonitoring(.timer, during: DeviceActivitySchedule(
                intervalStart: Calendar.current.dateComponents(comps, from: now),
                intervalEnd: Calendar.current.dateComponents(comps, from: end.addingTimeInterval(5)),
                repeats: false))
            timerEnd = end
            scheduleError = nil
        } catch {
            timerEnd = nil
            d.removeObject(forKey: "timerEnd")
            scheduleError = "Không đặt được hẹn giờ: \(error.localizedDescription)"
        }
        Shared.refreshScheduledHide()
    }

    func stopTimer() {
        timerEnd = nil
        d.removeObject(forKey: "timerEnd")
        center.stopMonitoring([.timer])
        Shared.refreshScheduledHide()
    }

    /// Lịch hằng ngày, ví dụ 22:00 → 07:00 (qua nửa đêm vẫn được).
    func saveDaily() {
        d.set(dailyOn, forKey: "dailyOn")
        saveDailyTimes()
        d.set(dailyOn, forKey: "dailyScheduled")
        scheduleError = nil
        center.stopMonitoring([.daily])
        if dailyOn {
            let cal = Calendar.current
            if Shared.schedule.dailyLength < HideSchedule.minimumMinutes {
                d.set(false, forKey: "dailyScheduled")
                scheduleError = "Lịch chưa chạy: giờ bắt đầu và kết thúc phải cách nhau ít nhất \(HideSchedule.minimumMinutes) phút."
            } else {
                do {
                    try center.startMonitoring(.daily, during: DeviceActivitySchedule(
                        intervalStart: cal.dateComponents([.hour, .minute], from: dailyStart),
                        intervalEnd: cal.dateComponents([.hour, .minute], from: dailyEnd),
                        repeats: true))
                } catch {
                    d.set(false, forKey: "dailyScheduled")
                    scheduleError = "Không đặt được lịch: \(error.localizedDescription)"
                }
            }
        }
        Shared.refreshScheduledHide()
    }

    private func saveDailyTimes() {
        d.set(HideSchedule.minutes(dailyStart), forKey: "dailyStartMin")
        d.set(HideSchedule.minutes(dailyEnd), forKey: "dailyEndMin")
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
