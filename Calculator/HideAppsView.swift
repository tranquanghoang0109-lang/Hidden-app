import SwiftUI
import Combine
import FamilyControls

/// Tab "Ẩn app": ẩn, khoá và hẹn giờ ẩn các app khác trên iPhone.
struct HideAppsView: View {
    var onClose: () -> Void
    @EnvironmentObject var lock: AppLockManager
    @State private var pickHide = false
    @State private var pickLock = false
    @State private var timerMinutes = 60
    @State private var confirmUnhide = false
    @State private var unhideDone = false
    private let tick = Timer.publish(every: 15, on: .main, in: .common).autoconnect()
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
                        footer: Text("App đã chọn biến khỏi màn hình chính và Thư viện ứng dụng. Tắt công tắc để hiện lại.\n\nLưu ý: khi hiện lại, iOS thường KHÔNG đưa app về chỗ cũ mà chỉ để trong Thư viện ứng dụng (vuốt sang trái hết cỡ ở màn hình chính, hoặc vuốt xuống để tìm tên app). Nhấn giữ app trong đó rồi kéo ra màn hình chính.")) {
                    Button("Chọn app cần ẩn (\(lock.hideSelection.applicationTokens.count))") { pickHide = true }
                        .disabled(!lock.authorized)
                    Toggle("Đang ẩn", isOn: $lock.hidingOn)
                        .disabled(!lock.authorized && !lock.hidingOn)   // luôn tắt được, kể cả khi quyền chưa kịp tải
                }

                Section(footer: Text("Gỡ ẩn ở mọi nơi cùng lúc: công tắc ở trên, hẹn giờ, lịch hằng ngày và các quy tắc \"Ẩn\" theo vị trí. App đang khoá vẫn giữ nguyên khoá.")) {
                    Button(role: .destructive) { confirmUnhide = true } label: {
                        Label(unhideDone ? "Đã hiện lại tất cả app ✓" : "Hiện lại tất cả app ngay", systemImage: "eye")
                    }
                    .confirmationDialog("Hiện lại tất cả app đang ẩn?", isPresented: $confirmUnhide, titleVisibility: .visible) {
                        Button("Hiện lại tất cả") { lock.unhideAll(); unhideDone = true }
                    } message: {
                        Text("App sẽ nằm trong Thư viện ứng dụng, bạn kéo ra màn hình chính nếu muốn.")
                    }
                }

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
                            .disabled(lock.hideSelection.applicationTokens.isEmpty)
                    }
                    Toggle("Lịch ẩn hằng ngày", isOn: $lock.dailyOn)
                        .onChange(of: lock.dailyOn) { _ in lock.saveDaily() }
                    if lock.dailyOn {
                        DatePicker("Từ", selection: $lock.dailyStart, displayedComponents: .hourAndMinute)
                            .onChange(of: lock.dailyStart) { _ in lock.saveDaily() }
                        DatePicker("Đến", selection: $lock.dailyEnd, displayedComponents: .hourAndMinute)
                            .onChange(of: lock.dailyEnd) { _ in lock.saveDaily() }
                    }
                    if lock.hideSelection.applicationTokens.isEmpty {
                        Text("Chưa có app nào trong danh sách ẩn nên hẹn giờ và lịch chưa có tác dụng. Bấm \"Chọn app cần ẩn\" ở trên. Nếu trước đây bạn đã tick cả nhóm, hãy bỏ tick rồi tick lại.")
                            .foregroundColor(.orange).font(.footnote)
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
            .onAppear { lock.refreshAuthorization(); lock.refreshSchedule(); unhideDone = false }
            .onReceive(tick) { _ in lock.refreshSchedule() }
            .familyActivityPicker(isPresented: $pickHide, selection: $lock.hideSelection)
            .familyActivityPicker(isPresented: $pickLock, selection: $lock.lockSelection)
        }
    }

    private func label(_ m: Int) -> String {
        m < 60 ? "\(m) phút" : m % 1440 == 0 ? "\(m / 1440) ngày" : "\(m / 60) giờ"
    }
}
