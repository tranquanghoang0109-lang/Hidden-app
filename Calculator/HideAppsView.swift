import SwiftUI
import FamilyControls

/// Tab "Ẩn app": ẩn, khoá và hẹn giờ ẩn các app khác trên iPhone.
struct HideAppsView: View {
    var onClose: () -> Void
    @EnvironmentObject var lock: AppLockManager
    @State private var pickHide = false
    @State private var pickLock = false
    @State private var timerMinutes = 60
    private let timerChoices = [15, 30, 60, 120, 240, 480, 1440]

    var body: some View {
        NavigationView {
            Form {
                if !lock.authorized {
                    Section(footer: Text("Cần cấp quyền Screen Time thì mới ẩn/khoá được app khác.")) {
                        Button("Cấp quyền Screen Time") { Task { await lock.requestAuthorization() } }
                    }
                }

                Section(header: Text("Ẩn ứng dụng"),
                        footer: Text("App đã chọn biến khỏi màn hình chính và Thư viện ứng dụng. Tắt công tắc để hiện lại.")) {
                    Button("Chọn app cần ẩn (\(lock.hideSelection.applicationTokens.count))") { pickHide = true }
                    Toggle("Đang ẩn", isOn: $lock.hidingOn)
                }.disabled(!lock.authorized)

                Section(header: Text("Hẹn giờ ẩn"),
                        footer: Text("Dùng danh sách app ở mục \"Ẩn ứng dụng\". iOS tự ẩn/hiện đúng giờ kể cả khi app này đang đóng. Tối thiểu 15 phút.")) {
                    if let end = lock.timerEnd {
                        HStack {
                            Text("Đang ẩn đến")
                            Spacer()
                            Text(end, style: .time).foregroundColor(.orange)
                        }
                        Button("Huỷ hẹn giờ, hiện lại ngay", role: .destructive) { lock.stopTimer() }
                    } else {
                        Picker("Ẩn trong", selection: $timerMinutes) {
                            ForEach(timerChoices, id: \.self) { Text(label($0)).tag($0) }
                        }
                        Button("Bắt đầu ẩn ngay") { lock.startTimer(minutes: timerMinutes) }
                    }
                    Toggle("Lịch ẩn hằng ngày", isOn: $lock.dailyOn)
                        .onChange(of: lock.dailyOn) { _ in lock.saveDaily() }
                    if lock.dailyOn {
                        DatePicker("Từ", selection: $lock.dailyStart, displayedComponents: .hourAndMinute)
                            .onChange(of: lock.dailyStart) { _ in lock.saveDaily() }
                        DatePicker("Đến", selection: $lock.dailyEnd, displayedComponents: .hourAndMinute)
                            .onChange(of: lock.dailyEnd) { _ in lock.saveDaily() }
                    }
                    if let err = lock.scheduleError { Text(err).foregroundColor(.red).font(.footnote) }
                }.disabled(!lock.authorized)

                LocationRulesSection().disabled(!lock.authorized)

                Section(header: Text("Khoá ứng dụng"),
                        footer: Text("Mở app đã khoá sẽ gặp màn hình chặn. Muốn dùng: vào đây tắt khoá.")) {
                    Button("Chọn app cần khoá (\(lock.lockSelection.applicationTokens.count))") { pickLock = true }
                    Toggle("Đang khoá", isOn: $lock.lockingOn)
                }.disabled(!lock.authorized)
            }
            .navigationTitle("Ẩn app")
            .toolbar { Button("Khoá lại", action: onClose) }
            .familyActivityPicker(isPresented: $pickHide, selection: $lock.hideSelection)
            .familyActivityPicker(isPresented: $pickLock, selection: $lock.lockSelection)
        }
    }

    private func label(_ m: Int) -> String {
        m < 60 ? "\(m) phút" : m % 1440 == 0 ? "\(m / 1440) ngày" : "\(m / 60) giờ"
    }
}
