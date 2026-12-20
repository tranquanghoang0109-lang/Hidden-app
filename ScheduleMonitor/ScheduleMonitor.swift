import DeviceActivity

/// iOS gọi phần này đúng giờ, kể cả khi app không mở.
class ScheduleMonitor: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        Shared.setScheduledHide(true)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        if activity == .timer {
            DeviceActivityCenter().stopMonitoring([.timer])
            Shared.defaults.removeObject(forKey: "timerEnd")
        }
        // Còn trong lịch hằng ngày thì giữ ẩn
        if !(activity == .timer && Shared.defaults.bool(forKey: "dailyActiveNow")) {
            Shared.setScheduledHide(false)
        }
    }
}
