import SwiftUI

/// Màn hình nguỵ trang: một máy tính hoạt động thật.
/// Gõ mật khẩu rồi bấm "=" để vào trang quản lý.
/// Nhấn giữ nút "=" 1 giây để mở bằng Face ID (nếu đã bật).
struct CalculatorView: View {
    var onSecretCode: () -> Void
    @State private var display = "0"
    @State private var typed = ""          // các phím số đã gõ liên tiếp
    @State private var acc: Double? = nil
    @State private var op: String? = nil
    @State private var fresh = true

    private let rows: [[String]] = [
        ["AC", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "−"],
        ["1", "2", "3", "+"],
        ["0", ",", "="]
    ]

    var body: some View {
        GeometryReader { geo in
            let w = (geo.size.width - 5 * 14) / 4
            VStack(spacing: 14) {
                Spacer()
                HStack {
                    Spacer()
                    Text(display)
                        .font(.system(size: 80, weight: .light))
                        .foregroundColor(.white)
                        .lineLimit(1).minimumScaleFactor(0.4)
                }.padding(.horizontal, 24)
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 14) {
                        ForEach(row, id: \.self) { key in
                            button(key, w: w)
                        }
                    }
                }
            }
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
    }

    @ViewBuilder
    private func button(_ key: String, w: CGFloat) -> some View {
        let isOp = ["÷", "×", "−", "+", "="].contains(key)
        let isFn = ["AC", "±", "%"].contains(key)
        let width = key == "0" ? w * 2 + 14 : w
        Text(key)
            .font(.system(size: 34, weight: .medium))
            .frame(width: width, height: w, alignment: key == "0" ? .leading : .center)
            .padding(.leading, key == "0" ? w / 2.6 : 0)
            .frame(width: width, height: w)
            .background(isOp ? Color.orange : isFn ? Color(white: 0.65) : Color(white: 0.2))
            .foregroundColor(isFn ? .black : .white)
            .clipShape(Capsule())
            .onTapGesture { press(key) }
            .onLongPressGesture(minimumDuration: 1) { if key == "=" { faceID() } }
    }

    private func press(_ key: String) {
        switch key {
        case "0"..."9":
            typed += key
            display = fresh || display == "0" ? key : display + key
            fresh = false
        case ",":
            if fresh { display = "0," ; fresh = false } else if !display.contains(",") { display += "," }
        case "AC":
            display = "0"; acc = nil; op = nil; fresh = true; typed = ""
        case "±":
            if let v = value { display = format(-v) }
        case "%":
            if let v = value { display = format(v / 100) }
        case "=":
            if Passcode.check(typed) { typed = ""; display = "0"; acc = nil; op = nil; fresh = true; onSecretCode(); return }
            compute(); op = nil; fresh = true; typed = ""
        default: // phép tính
            compute(); op = key; fresh = true; typed = ""
        }
    }

    private var value: Double? { Double(display.replacingOccurrences(of: ",", with: ".")) }

    private func compute() {
        guard let v = value else { return }
        if let a = acc, let o = op, !fresh {
            let r: Double
            switch o {
            case "+": r = a + v
            case "−": r = a - v
            case "×": r = a * v
            default:  r = v == 0 ? .nan : a / v
            }
            display = r.isNaN ? "Lỗi" : format(r)
            acc = r
        } else { acc = v }
    }

    private func format(_ d: Double) -> String {
        let f = NumberFormatter()
        f.maximumFractionDigits = 8
        f.decimalSeparator = ","
        f.usesGroupingSeparator = false
        return f.string(from: NSNumber(value: d)) ?? "0"
    }

    private func faceID() { Biometric.unlock(onSecretCode) }
}

struct SetupPasscodeView: View {
    var done: () -> Void
    @State private var code = ""
    var body: some View {
        NavigationView {
            Form {
                Section(footer: Text("Sau này: mở app, gõ mật khẩu này trên máy tính rồi bấm \"=\" để vào trang ẩn app.")) {
                    SecureField("Mật khẩu (chỉ số, 4–8 chữ số)", text: $code).keyboardType(.numberPad)
                }
                Button("Lưu") { Passcode.set(code); done() }
                    .disabled(code.count < 4 || code.count > 8 || !code.allSatisfy(\.isNumber))
            }
            .navigationTitle("Tạo mật khẩu")
        }
        .interactiveDismissDisabled()
    }
}
