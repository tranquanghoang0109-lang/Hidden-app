import SwiftUI
import LocalAuthentication

/// Danh sách kiểu nguỵ trang. Mỗi kiểu có màn hình riêng, icon riêng và cách mở kho riêng.
enum Disguise: String, CaseIterable, Identifiable {
    case calculator, notes, weather, clock, calendar, compass
    var id: String { rawValue }

    var name: String {
        switch self {
        case .calculator: return "Máy tính"
        case .notes:      return "Ghi chú"
        case .weather:    return "Thời tiết"
        case .clock:      return "Đồng hồ"
        case .calendar:   return "Lịch"
        case .compass:    return "La bàn"
        }
    }

    /// Tên scheme trong Xcode (xem project.yml) để cài app với đúng tên này
    var schemeName: String {
        switch self {
        case .calculator: return "May tinh"
        case .notes:      return "Ghi chu"
        case .weather:    return "Thoi tiet"
        case .clock:      return "Dong ho"
        case .calendar:   return "Lich"
        case .compass:    return "La ban"
        }
    }

    /// Tên bộ icon thay thế (nil = icon chính Máy tính)
    var iconName: String? {
        switch self {
        case .calculator: return nil
        case .notes:      return "AppIcon-Notes"
        case .weather:    return "AppIcon-Weather"
        case .clock:      return "AppIcon-Clock"
        case .calendar:   return "AppIcon-Calendar"
        case .compass:    return "AppIcon-Compass"
        }
    }

    /// Ảnh icon dùng để xem trước trong Cài đặt và lưu ra làm icon lối tắt
    var previewImage: String {
        switch self {
        case .calculator: return "Icon-Calculator"
        case .notes:      return "Icon-Notes"
        case .weather:    return "Icon-Weather"
        case .clock:      return "Icon-Clock"
        case .calendar:   return "Icon-Calendar"
        case .compass:    return "Icon-Compass"
        }
    }

    /// Đổi icon trên màn hình chính cho khớp kiểu nguỵ trang này.
    /// iOS sẽ hiện một thông báo nhỏ "Bạn đã thay đổi biểu tượng…" — đây là việc bắt buộc của iOS.
    func applyIcon() {
        guard UIApplication.shared.supportsAlternateIcons,
              UIApplication.shared.alternateIconName != iconName else { return }
        UIApplication.shared.setAlternateIconName(iconName)
    }

    /// Tên đang hiện dưới icon gốc. iOS cố định tên này lúc cài app, app không tự sửa được.
    static var installedName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Disguise.calculator.name
    }

    private static var iconPending = false

    /// Cài lại app bằng scheme khác (vd "La ban") thì tên đã đổi thành "La bàn":
    /// tự chuyển màn hình nguỵ trang và icon theo tên mới. Không đổi tên thì giữ nguyên lựa chọn cũ.
    static func syncWithAppName() {
        let d = UserDefaults.standard
        let last = d.string(forKey: "lastInstalledName") ?? Disguise.calculator.name
        let now = installedName
        d.set(now, forKey: "lastInstalledName")
        guard now != last, let match = allCases.first(where: { $0.name == now }) else { return }
        d.set(match.rawValue, forKey: "disguise")
        iconPending = true
    }

    /// Chỉ đổi được icon khi app đã hiện trên màn hình
    static func applyPendingIcon() {
        guard iconPending else { return }
        iconPending = false
        (Disguise(rawValue: UserDefaults.standard.string(forKey: "disguise") ?? "") ?? .calculator).applyIcon()
    }

    /// Cách mở kho bí mật
    var howToOpen: String {
        switch self {
        case .calculator: return "Gõ mật khẩu rồi bấm \"=\". Nhấn giữ \"=\" để dùng Face ID."
        case .notes:      return "Gõ mật khẩu vào ô Tìm kiếm rồi bấm Tìm."
        case .weather:    return "Chạm nhanh 3 lần vào số nhiệt độ lớn, rồi nhập mật khẩu."
        case .clock:      return "Chạm nhanh 3 lần vào giờ lớn ở trên cùng, rồi nhập mật khẩu."
        case .calendar:   return "Chạm nhanh 3 lần vào tên tháng, rồi nhập mật khẩu."
        case .compass:    return "Chạm nhanh 3 lần vào số độ, rồi nhập mật khẩu."
        }
    }

    @ViewBuilder
    func screen(onSecretCode: @escaping () -> Void) -> some View {
        switch self {
        case .calculator: CalculatorView(onSecretCode: onSecretCode)
        case .notes:      NotesDisguiseView(onSecretCode: onSecretCode)
        case .weather:    WeatherDisguiseView(onSecretCode: onSecretCode)
        case .clock:      ClockDisguiseView(onSecretCode: onSecretCode)
        case .calendar:   CalendarDisguiseView(onSecretCode: onSecretCode)
        case .compass:    CompassDisguiseView(onSecretCode: onSecretCode)
        }
    }
}

enum Biometric {
    static var enabled: Bool { UserDefaults.standard.bool(forKey: "faceIDEnabled") }
    static func unlock(_ success: @escaping () -> Void) {
        guard enabled else { return }
        LAContext().evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Mở khoá") { ok, _ in
            if ok { DispatchQueue.main.async { Passcode.lastMode = .real; success() } }
        }
    }
}

/// Chạm nhanh 3 lần vào một chỗ để hiện bàn phím mật khẩu ẩn.
struct SecretEntry: ViewModifier {
    var onSecretCode: () -> Void
    @State private var showPad = false
    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .onTapGesture(count: 3) { showPad = true }
            .sheet(isPresented: $showPad) {
                HiddenPad { showPad = false; onSecretCode() }
                    .presentationDetents([.medium])
            }
    }
}

extension View {
    func secretEntry(_ onSecretCode: @escaping () -> Void) -> some View {
        modifier(SecretEntry(onSecretCode: onSecretCode))
    }
}

/// Bàn phím số kín đáo. Nhập sai thì chỉ rung nhẹ, không báo gì.
struct HiddenPad: View {
    var success: () -> Void
    @State private var code = ""
    @Environment(\.dismiss) private var dismiss
    private let keys = ["1","2","3","4","5","6","7","8","9","⌫","0","✓"]

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                ForEach(0..<max(code.count, 4), id: \.self) { i in
                    Circle().fill(i < code.count ? Color.primary : Color.secondary.opacity(0.3)).frame(width: 12, height: 12)
                }
            }
            .padding(.top, 24)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                ForEach(keys, id: \.self) { k in
                    Button { tap(k) } label: {
                        Text(k).font(.title2).frame(maxWidth: .infinity, minHeight: 54)
                            .background(Color.secondary.opacity(0.15)).clipShape(Capsule())
                    }.foregroundColor(.primary)
                }
            }
            .padding(.horizontal, 30)
            if Biometric.enabled {
                Button { Biometric.unlock(success) } label: { Image(systemName: "faceid").font(.title) }
            }
            Spacer()
        }
    }

    private func tap(_ k: String) {
        switch k {
        case "⌫": if !code.isEmpty { code.removeLast() }
        case "✓":
            if Passcode.check(code) { success() } else {
                UINotificationFeedbackGenerator().notificationOccurred(.error); code = ""
            }
        default:
            if code.count < 8 { code += k }
            if code.count >= 4 && Passcode.check(code) { success() }
        }
    }
}
