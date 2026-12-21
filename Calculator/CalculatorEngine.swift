import Foundation

/// Bộ tính toán chạy giống app Máy tính của iPhone (iOS 26):
/// - Gõ đến đâu hiện cả biểu thức đến đó, ví dụ "12+5×3".
/// - Nhân, chia làm trước; cộng, trừ làm sau (12+5×3 = 27).
/// - Bấm "=" thì biểu thức thu nhỏ lên trên, kết quả hiện to bên dưới.
/// - ⌫ xoá từng chữ số. C xoá cả số đang gõ, AC xoá hết.
/// - "a + b%" tính b% của a, giống iPhone (50+10% = 55).
struct CalculatorEngine {
    enum Op: String {
        case add = "+", sub = "−", mul = "×", div = "÷"
    }

    /// Một số trong biểu thức
    struct Entry {
        var text = ""              // các chữ số đang gõ, dấu thập phân lưu là "."
        var raw = ""               // đúng các phím đã bấm (giữ cả số 0 ở đầu) để so mật khẩu
        var negative = false
        var percent = false
        var fixed: Double? = nil   // số lấy từ kết quả trước hoặc từ lịch sử

        var base: Double {
            let typed = Double(text.hasSuffix(".") ? text + "0" : text) ?? 0
            let v = fixed ?? typed
            return negative ? -v : v
        }
    }

    static let maxDigits = 15

    let fmt = NumberText()
    private(set) var nums: [Entry] = []
    private(set) var ops: [Op] = []
    /// Sau khi bấm "=": biểu thức vừa tính và kết quả (nil nghĩa là lỗi, ví dụ chia cho 0)
    private(set) var finished: (expression: String, value: Double?)? = nil

    // MARK: - Hiển thị

    /// Dòng số to
    var mainText: String {
        if let f = finished { return f.value.map(fmt.value) ?? "Lỗi" }
        if nums.isEmpty { return "0" }
        return expressionText(nums, ops)
    }

    /// Dòng nhỏ màu xám phía trên (chỉ có sau khi bấm "=")
    var secondaryText: String? { finished?.expression }

    /// Nhãn của phím thứ hai hàng trên cùng
    var clearLabel: String { isTypingNumber ? "C" : "AC" }

    /// Các chữ số vừa gõ liên tiếp (chưa có dấu phẩy, ±, %) để so với mật khẩu
    var passcodeCandidate: String? {
        guard finished == nil, let i = editingIndex else { return nil }
        let e = nums[i]
        guard e.fixed == nil, !e.negative, !e.percent, !e.raw.isEmpty,
              e.raw.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return e.raw
    }

    /// Giá trị đang hiện, để sao chép
    var currentValue: Double? {
        if let f = finished { return f.value }
        guard let i = editingIndex else { return nil }
        return nums[i].base
    }

    // MARK: - Phím

    mutating func digit(_ d: Character) {
        if finished != nil { reset() }
        let s = String(d)
        guard let i = editingIndex else {
            nums.append(Entry(text: s, raw: s))
            return
        }
        var e = nums[i]
        if e.fixed != nil { nums[i] = Entry(text: s, raw: s); return }   // gõ đè lên kết quả cũ
        if e.percent { return }
        if e.text == "0" {
            e.text = s                                                      // bỏ số 0 ở đầu
        } else {
            guard e.text.filter(\.isNumber).count < Self.maxDigits else { return }
            e.text += s
        }
        if e.raw.count < 16 { e.raw += s }
        nums[i] = e
    }

    mutating func decimal() {
        if finished != nil { reset() }
        guard let i = editingIndex else {
            nums.append(Entry(text: "0.", raw: "."))
            return
        }
        var e = nums[i]
        if e.fixed != nil { nums[i] = Entry(text: "0.", raw: "."); return }
        if e.percent || e.text.contains(".") { return }
        e.text += e.text.isEmpty ? "0." : "."
        e.raw += "."
        nums[i] = e
    }

    mutating func op(_ o: Op) {
        if let f = finished {
            reset()
            if let v = f.value { nums = [Entry(fixed: v)] }   // tính tiếp từ kết quả
        }
        if nums.isEmpty { nums = [Entry(text: "0", raw: "0")] }
        if editingIndex == nil {
            ops[ops.count - 1] = o                             // bấm phép tính khác thì thay
        } else {
            ops.append(o)
        }
    }

    /// Trả về biểu thức và kết quả để lưu lịch sử; nil nếu chưa có phép tính nào.
    @discardableResult
    mutating func equals() -> (expression: String, value: Double?)? {
        guard finished == nil, !nums.isEmpty else { return nil }
        var o = ops
        if nums.count == o.count { o.removeLast() }            // bỏ dấu phép tính thừa ở cuối
        guard !o.isEmpty || nums[0].percent else { return nil }
        let n = Array(nums.prefix(o.count + 1))
        let result = (expression: expressionText(n, o), value: Self.evaluate(n, o))
        finished = result
        return result
    }

    mutating func toggleSign() {
        if let f = finished {
            guard let v = f.value else { return }
            reset()
            nums = [Entry(fixed: -v)]
            return
        }
        if let i = editingIndex {
            nums[i].negative.toggle()
        } else {
            nums.append(Entry(text: "0", negative: true))
        }
    }

    mutating func percent() {
        if let f = finished {
            guard let v = f.value else { return }
            reset()
            nums = [Entry(percent: true, fixed: v)]
            return
        }
        if let i = editingIndex { nums[i].percent.toggle() }
    }

    /// Phím C / AC
    mutating func clear() {
        if isTypingNumber { nums.removeLast() } else { reset() }
    }

    /// Phím ⌫ (và vuốt ngang trên màn hình số)
    mutating func backspace() {
        if let f = finished {
            if f.value == nil { reset() }
            return
        }
        guard let i = editingIndex else {
            if !ops.isEmpty { ops.removeLast() }
            return
        }
        var e = nums[i]
        if e.percent { e.percent = false; nums[i] = e; return }
        if e.fixed != nil { nums.removeLast(); return }
        if !e.text.isEmpty { e.text.removeLast() }
        if !e.raw.isEmpty { e.raw.removeLast() }
        if e.text.isEmpty { nums.removeLast() } else { nums[i] = e }
    }

    /// Lấy một kết quả trong lịch sử ra dùng
    mutating func insert(_ v: Double) {
        if finished != nil { reset() }
        if let i = editingIndex { nums[i] = Entry(fixed: v) } else { nums.append(Entry(fixed: v)) }
    }

    mutating func reset() {
        nums = []
        ops = []
        finished = nil
    }

    // MARK: - Bên trong

    /// Vị trí số đang gõ (nil nếu đang đứng sau dấu phép tính hoặc chưa gõ gì)
    private var editingIndex: Int? {
        !nums.isEmpty && nums.count == ops.count + 1 ? nums.count - 1 : nil
    }

    private var isTypingNumber: Bool {
        guard finished == nil, let i = editingIndex else { return false }
        if nums.count == 1 {
            let e = nums[0]
            return !(e.text == "0" && e.fixed == nil && !e.negative && !e.percent)
        }
        return i > 0
    }

    private func expressionText(_ nums: [Entry], _ ops: [Op]) -> String {
        var s = ""
        for (i, e) in nums.enumerated() {
            s += entryText(e, first: i == 0)
            if i < ops.count { s += ops[i].rawValue }
        }
        return s
    }

    private func entryText(_ e: Entry, first: Bool) -> String {
        var magnitude: String
        var isNegative = e.negative
        if let f = e.fixed {
            magnitude = fmt.value(abs(f))
            if f < 0 { isNegative.toggle() }
        } else {
            magnitude = fmt.typing(e.text.isEmpty ? "0" : e.text)
        }
        if isNegative {
            magnitude = "-" + magnitude
            if !first { magnitude = "(" + magnitude + ")" }
        }
        return e.percent ? magnitude + "%" : magnitude
    }

    private static func value(at j: Int, _ nums: [Entry], _ ops: [Op]) -> Double? {
        let e = nums[j]
        guard e.percent else { return e.base }
        if j > 0, ops[j - 1] == .add || ops[j - 1] == .sub {
            guard let left = evaluate(Array(nums[0..<j]), Array(ops[0..<(j - 1)])) else { return nil }
            return left * e.base / 100
        }
        return e.base / 100
    }

    static func evaluate(_ nums: [Entry], _ ops: [Op]) -> Double? {
        guard !nums.isEmpty, var term = value(at: 0, nums, ops) else { return nil }
        var total = 0.0
        for i in 0..<min(ops.count, nums.count - 1) {
            guard let v = value(at: i + 1, nums, ops) else { return nil }
            switch ops[i] {
            case .mul: term *= v
            case .div:
                if v == 0 { return nil }
                term /= v
            case .add: total += term; term = v
            case .sub: total += term; term = -v
            }
        }
        let r = total + term
        return r.isFinite ? r : nil
    }
}

/// Định dạng số theo vùng của máy (tiếng Việt: 1.234.567,89), giống app Máy tính.
struct NumberText {
    let locale: Locale
    let decimal: String
    let group: String

    init(locale: Locale = .current) {
        self.locale = locale
        decimal = locale.decimalSeparator ?? ","
        group = locale.groupingSeparator ?? "."
    }

    /// Số đang gõ: thêm dấu ngăn hàng nghìn, giữ nguyên phần thập phân đang gõ (vd "1.250,50")
    func typing(_ text: String) -> String {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        let intPart = parts.first.map(String.init).flatMap { $0.isEmpty ? nil : $0 } ?? "0"
        var grouped = ""
        for (i, ch) in intPart.enumerated() {
            if i > 0 && (intPart.count - i) % 3 == 0 { grouped += group }
            grouped.append(ch)
        }
        if parts.count > 1 { grouped += decimal + parts[1] }
        return grouped
    }

    /// Kết quả tính: tối đa 12 chữ số có nghĩa, số quá to hoặc quá nhỏ thì dùng dạng 1,234568e15
    func value(_ v: Double) -> String {
        let a = abs(v)
        let f = NumberFormatter()
        f.locale = locale
        f.usesSignificantDigits = true
        if a != 0 && (a >= 1e12 || a < 1e-8) {
            f.numberStyle = .scientific
            f.maximumSignificantDigits = 7
            f.exponentSymbol = "e"
        } else {
            f.numberStyle = .decimal
            f.maximumSignificantDigits = 12
        }
        return f.string(from: NSNumber(value: v == 0 ? 0 : v)) ?? "0"
    }
}
