import SwiftUI

/// Màn hình nguỵ trang: máy tính giống app Máy tính của iPhone (iOS 26).
/// Bố cục phím:   ⌫  AC  %  ÷
///                7   8   9  ×
///                4   5   6  −
///                1   2   3  +
///                ±   0   ,  =
/// Mở kho: gõ mật khẩu rồi bấm "=". Nhấn giữ "=" 1 giây để mở bằng Face ID (nếu đã bật).
struct CalculatorView: View {
    var onSecretCode: () -> Void

    @State private var calc = CalculatorEngine()
    @State private var showHistory = false
    @State private var ignoreTapUntil = Date.distantPast   // sau khi nhấn giữ, bỏ qua lần nhả tay
    @AppStorage("calcHistory") private var historyData = Data()

    enum Key: Hashable {
        case digit(Character), decimal, op(CalculatorEngine.Op), equals
        case backspace, clear, sign, percent
    }

    private let rows: [[Key]] = [
        [.backspace, .clear, .percent, .op(.div)],
        [.digit("7"), .digit("8"), .digit("9"), .op(.mul)],
        [.digit("4"), .digit("5"), .digit("6"), .op(.sub)],
        [.digit("1"), .digit("2"), .digit("3"), .op(.add)],
        [.sign, .digit("0"), .decimal, .equals],
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 14
            let side: CGFloat = 18
            let size = min((geo.size.width - side * 2 - spacing * 3) / 4, 96)
            VStack(spacing: spacing) {
                topBar
                Spacer(minLength: 0)
                display
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: spacing) {
                        ForEach(rows[r], id: \.self) { key in
                            keyButton(key, size: size)
                        }
                    }
                }
            }
            .padding(.horizontal, side)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
        .sheet(isPresented: $showHistory) {
            CalcHistoryView(records: history, onPick: { v in
                calc.insert(v)
                showHistory = false
            }, onClear: { history = [] })
        }
    }

    // MARK: - Thanh trên cùng (lịch sử, chế độ)

    private var topBar: some View {
        HStack {
            Button { showHistory = true } label: {
                Image(systemName: "list.bullet")
            }
            .buttonStyle(GlassCircleStyle())

            Spacer()

            Menu {
                Button {} label: { Label("Cơ bản", systemImage: "checkmark") }
                Button("Khoa học") {}.disabled(true)
                Button("Ghi chú toán học") {}.disabled(true)
                Divider()
                Button("Chuyển đổi") {}.disabled(true)
            } label: {
                CalculatorGlyph()
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color(white: 0.16)))
                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 0.5))
            }
        }
        .padding(.top, 6)
    }

    // MARK: - Màn hình số

    private var display: some View {
        VStack(alignment: .trailing, spacing: 2) {
            if let top = calc.secondaryText {
                Text(top)
                    .font(.system(size: 32, weight: .regular))
                    .foregroundColor(Color(white: 0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            Text(calc.mainText)
                .font(.system(size: 90, weight: .light))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = calc.mainText
                    } label: { Label("Sao chép", systemImage: "doc.on.doc") }
                }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        // Vuốt ngang trên dãy số để xoá chữ số cuối, giống iPhone
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { v in
                if abs(v.translation.width) > 40, abs(v.translation.height) < 40 { calc.backspace() }
            }
        )
    }

    // MARK: - Phím

    @ViewBuilder
    private func keyButton(_ key: Key, size: CGFloat) -> some View {
        Button {
            if Date() < ignoreTapUntil { ignoreTapUntil = .distantPast; return }
            press(key)
        } label: {
            keyLabel(key, size: size)
        }
        .buttonStyle(CalcKeyStyle(color: color(for: key)))
        .frame(width: size, height: size)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 1).onEnded { _ in
                switch key {
                case .equals where Biometric.enabled:
                    ignoreTapUntil = Date().addingTimeInterval(2)
                    Biometric.unlock(onSecretCode)
                case .backspace:
                    ignoreTapUntil = Date().addingTimeInterval(2)
                    calc.reset()                       // nhấn giữ ⌫ = xoá hết
                default: break
                }
            }
        )
    }

    @ViewBuilder
    private func keyLabel(_ key: Key, size: CGFloat) -> some View {
        let symbolFont = Font.system(size: size * 0.38, weight: .medium)
        switch key {
        case .digit(let d):
            Text(String(d)).font(.system(size: size * 0.45, weight: .regular))
        case .decimal:
            Text(calc.fmt.decimal).font(.system(size: size * 0.45, weight: .regular))
        case .clear:
            Text(calc.clearLabel).font(.system(size: size * 0.38, weight: .medium))
        case .op(let o):
            Image(systemName: Self.symbol(for: o)).font(symbolFont)
        case .equals:
            Image(systemName: "equal").font(symbolFont)
        case .backspace:
            Image(systemName: "delete.left").font(.system(size: size * 0.33, weight: .medium))
        case .sign:
            Image(systemName: "plus.forwardslash.minus").font(.system(size: size * 0.36, weight: .medium))
        case .percent:
            Image(systemName: "percent").font(symbolFont)
        }
    }

    private static func symbol(for o: CalculatorEngine.Op) -> String {
        switch o {
        case .add: return "plus"
        case .sub: return "minus"
        case .mul: return "multiply"
        case .div: return "divide"
        }
    }

    private func color(for key: Key) -> Color {
        switch key {
        case .op, .equals:               return Color(red: 1.0, green: 0.62, blue: 0.04)   // cam
        case .backspace, .clear, .percent: return Color(red: 0.36, green: 0.36, blue: 0.37) // xám sáng
        default:                         return Color(red: 0.2, green: 0.2, blue: 0.2)      // xám đậm
        }
    }

    private func press(_ key: Key) {
        switch key {
        case .digit(let d): calc.digit(d)
        case .decimal:      calc.decimal()
        case .op(let o):    calc.op(o)
        case .sign:         calc.toggleSign()
        case .percent:      calc.percent()
        case .clear:        calc.clear()
        case .backspace:    calc.backspace()
        case .equals:
            if let code = calc.passcodeCandidate, Passcode.check(code) {
                calc.reset()
                onSecretCode()
                return
            }
            if let r = calc.equals(), let v = r.value {
                var h = history
                h.append(CalcRecord(expression: r.expression, result: calc.mainText, value: v))
                history = Array(h.suffix(50))
            }
        }
    }

    // MARK: - Lịch sử (lưu trên máy, giống app thật)

    private var history: [CalcRecord] {
        get { (try? JSONDecoder().decode([CalcRecord].self, from: historyData)) ?? [] }
        nonmutating set { historyData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }
}

// MARK: - Kiểu phím

/// Phím tròn, sáng lên và phồng nhẹ khi bấm như iOS 26
struct CalcKeyStyle: ButtonStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                Circle()
                    .fill(color)
                    .brightness(configuration.isPressed ? 0.2 : 0)
            )
            .overlay(
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 0.5)
            )
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 1.06 : 1)
            .animation(.easeOut(duration: configuration.isPressed ? 0.06 : 0.35), value: configuration.isPressed)
    }
}

/// Nút tròn nhỏ ở thanh trên cùng
struct GlassCircleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .medium))
            .foregroundColor(.white)
            .frame(width: 44, height: 44)
            .background(Circle().fill(Color(white: 0.16)))
            .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 0.5))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Hình cái máy tính nhỏ cho nút chọn chế độ
struct CalculatorGlyph: View {
    var body: some View {
        VStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 1).frame(width: 10, height: 3)
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 0.5).frame(width: 2.5, height: 2.5)
                    }
                }
            }
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 3.5)
        .overlay(RoundedRectangle(cornerRadius: 3.5).stroke(lineWidth: 1.6))
        .foregroundColor(.white)
    }
}

// MARK: - Lịch sử

struct CalcRecord: Codable, Identifiable, Hashable {
    var id = UUID()
    var expression: String
    var result: String
    var value: Double
}

struct CalcHistoryView: View {
    let records: [CalcRecord]
    var onPick: (Double) -> Void
    var onClear: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                ForEach(Array(records.reversed())) { r in
                    Button { onPick(r.value) } label: {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(r.expression).font(.body).foregroundColor(.secondary)
                            Text(r.result).font(.title2).foregroundColor(.primary)
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
            }
            .listStyle(.plain)
            .overlay {
                if records.isEmpty { Text("Không có lịch sử").foregroundColor(.secondary) }
            }
            .navigationTitle("Lịch sử")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Xoá") { onClear(); dismiss() }.disabled(records.isEmpty)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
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
