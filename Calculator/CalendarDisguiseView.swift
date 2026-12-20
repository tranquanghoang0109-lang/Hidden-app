import SwiftUI

/// Nguỵ trang Lịch: lịch tháng thật, vuốt qua lại được.
struct CalendarDisguiseView: View {
    var onSecretCode: () -> Void
    @State private var month = Date()
    private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.firstWeekday = 2; c.locale = Locale(identifier: "vi_VN"); return c }()

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                HStack {
                    Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                    Spacer()
                    Text(title).font(.title.bold()).secretEntry(onSecretCode)
                    Spacer()
                    Button { shift(1) } label: { Image(systemName: "chevron.right") }
                }
                .padding(.horizontal)
                let cols = Array(repeating: GridItem(.flexible()), count: 7)
                LazyVGrid(columns: cols, spacing: 14) {
                    ForEach(["T2","T3","T4","T5","T6","T7","CN"], id: \.self) { Text($0).font(.caption).foregroundColor(.secondary) }
                    ForEach(Array(cells.enumerated()), id: \.offset) { _, d in
                        if let d {
                            let today = cal.isDateInToday(d)
                            Text("\(cal.component(.day, from: d))")
                                .frame(width: 36, height: 36)
                                .background(today ? Color.red : Color.clear).clipShape(Circle())
                                .foregroundColor(today ? .white : .primary)
                        } else { Text("") }
                    }
                }
                .padding(.horizontal)
                Divider()
                List {
                    Text("Không có sự kiện").foregroundColor(.secondary)
                }.listStyle(.plain)
            }
            .navigationTitle("Lịch").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Hôm nay") { month = Date() } }
            .gesture(DragGesture().onEnded { v in if abs(v.translation.width) > 60 { shift(v.translation.width < 0 ? 1 : -1) } })
        }
    }

    private var title: String {
        "Tháng \(cal.component(.month, from: month)), \(String(cal.component(.year, from: month)))"
    }
    private func shift(_ n: Int) { month = cal.date(byAdding: .month, value: n, to: month) ?? month }
    private var cells: [Date?] {
        let start = cal.date(from: cal.dateComponents([.year, .month], from: month))!
        let count = cal.range(of: .day, in: .month, for: start)!.count
        let lead = (cal.component(.weekday, from: start) - cal.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + (0..<count).map { cal.date(byAdding: .day, value: $0, to: start) }
    }
}
