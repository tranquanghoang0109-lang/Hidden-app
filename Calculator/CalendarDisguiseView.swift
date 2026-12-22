import SwiftUI

/// Nguỵ trang Lịch: lịch tháng thật, vuốt qua lại và chọn ngày được.
struct CalendarDisguiseView: View {
    var onSecretCode: () -> Void
    @State private var month = Date()
    @State private var selected = Date()
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        c.locale = Locale(identifier: "vi_VN")
        return c
    }()

    var body: some View {
        VStack(spacing: 0) {
            topBar
            HStack(alignment: .firstTextBaseline) {
                Text("Tháng \(cal.component(.month, from: month))")
                    .font(.largeTitle.bold())
                    .secretEntry(onSecretCode)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)

            weekHeader
            Divider()
            grid
            Divider().padding(.top, 4)
            dayDetail
        }
        .background(Color.black.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 24) {
            Button { shift(-12) } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left").fontWeight(.semibold)
                    Text(String(cal.component(.year, from: month)))
                }
            }
            Spacer()
            Button { shift(-1) } label: { Image(systemName: "chevron.up") }
            Button { shift(1) } label: { Image(systemName: "chevron.down") }
            Button("Hôm nay") {
                withAnimation(.easeInOut(duration: 0.2)) { month = Date(); selected = Date() }
            }
        }
        .font(.body)
        .tint(.red)
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    private var weekHeader: some View {
        HStack(spacing: 0) {
            ForEach(["T2", "T3", "T4", "T5", "T6", "T7", "CN"], id: \.self) { d in
                Text(d)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(d == "T7" || d == "CN" ? .secondary : .primary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
    }

    private var grid: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
        return LazyVGrid(columns: cols, spacing: 0) {
            ForEach(Array(cells.enumerated()), id: \.offset) { i, d in
                if let d { dayCell(d, weekend: i % 7 >= 5) } else { Color.clear.frame(height: 52) }
            }
        }
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 25).onEnded { v in
                let w = v.translation.width, h = v.translation.height
                let move = abs(w) > abs(h) ? w : h
                if abs(move) > 50 { shift(move < 0 ? 1 : -1) }
            }
        )
    }

    private func dayCell(_ d: Date, weekend: Bool) -> some View {
        let today = cal.isDateInToday(d)
        let picked = cal.isDate(d, inSameDayAs: selected)
        let fill: Color = picked ? (today ? .red : .white) : .clear
        let ink: Color = picked ? (today ? .white : .black) : (today ? .red : (weekend ? .secondary : .primary))
        return Button { selected = d } label: {
            Text("\(cal.component(.day, from: d))")
                .font(.system(size: 21, weight: today || picked ? .semibold : .regular))
                .foregroundColor(ink)
                .frame(width: 40, height: 40)
                .background(Circle().fill(fill))
                .frame(maxWidth: .infinity, minHeight: 52)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var dayDetail: some View {
        VStack(spacing: 0) {
            HStack {
                Text(longDate(selected)).font(.subheadline.weight(.semibold))
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(Color(white: 0.09))
            Spacer()
            Text("Không có sự kiện").font(.title3).foregroundColor(.secondary)
            Spacer()
        }
    }

    private func longDate(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        f.dateFormat = "EEEE, d MMMM, yyyy"
        let s = f.string(from: d)
        return s.prefix(1).uppercased() + String(s.dropFirst())
    }

    private func shift(_ n: Int) {
        withAnimation(.easeInOut(duration: 0.2)) {
            month = cal.date(byAdding: .month, value: n, to: month) ?? month
        }
    }

    private var cells: [Date?] {
        guard let start = cal.date(from: cal.dateComponents([.year, .month], from: month)),
              let count = cal.range(of: .day, in: .month, for: start)?.count else { return [] }
        let lead = (cal.component(.weekday, from: start) - cal.firstWeekday + 7) % 7
        let days: [Date?] = (0..<count).map { cal.date(byAdding: .day, value: $0, to: start) }
        return Array(repeating: nil, count: lead) + days
    }
}
