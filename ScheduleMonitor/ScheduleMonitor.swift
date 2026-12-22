import Foundation
import DeviceActivity

/// iOS gọi phần này đúng giờ, kể cả khi app không mở.
/// Mỗi lần được gọi đều tính lại từ dữ liệu đã lưu chứ không bật/tắt thẳng, vì:
/// - hẹn giờ và lịch hằng ngày có thể chồng lên nhau;
/// - `stopMonitoring` trong app cũng làm iOS gọi `intervalDidEnd`, dù chưa hết giờ.
class ScheduleMonitor: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        update()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        update()
    }

    private func update() {
        // Cộng 1 phút phòng khi iOS gọi sớm vài giây so với giờ đã hẹn
        Shared.refreshScheduledHide(at: Date().addingTimeInterval(60))
    }
}
