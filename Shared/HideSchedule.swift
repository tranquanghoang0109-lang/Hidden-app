import Foundation

/// Quyết định "lúc này có phải ẩn theo thời gian không". App và phần mở rộng dùng chung
/// đúng một cách tính này, nên hẹn giờ và lịch hằng ngày không tắt nhầm của nhau.
struct HideSchedule {
    /// iOS chỉ nhận khoảng thời gian từ 15 phút trở lên.
    static let minimumMinutes = 15

    var timerEnd: Date?
    var dailyOn = false
    var dailyStart = 22 * 60   // phút tính từ 0 giờ
    var dailyEnd = 7 * 60

    /// Độ dài lịch hằng ngày tính bằng phút (qua nửa đêm vẫn đúng)
    var dailyLength: Int { (dailyEnd - dailyStart + 1440) % 1440 }

    func shouldHide(at date: Date, calendar: Calendar = .current) -> Bool {
        if let end = timerEnd, end > date { return true }
        return dailyOn && isInsideDaily(HideSchedule.minutes(date, calendar))
    }

    func isInsideDaily(_ n: Int) -> Bool {
        dailyStart <= dailyEnd ? (n >= dailyStart && n < dailyEnd) : (n >= dailyStart || n < dailyEnd)
    }

    static func minutes(_ date: Date, _ calendar: Calendar = .current) -> Int {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }
}
