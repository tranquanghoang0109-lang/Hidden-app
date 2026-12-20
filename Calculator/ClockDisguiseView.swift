import SwiftUI

/// Nguỵ trang Đồng hồ: giờ thế giới chạy thật.
struct ClockDisguiseView: View {
    var onSecretCode: () -> Void
    private let zones: [(String, String)] = [
        ("Hà Nội", "Asia/Ho_Chi_Minh"), ("Tokyo", "Asia/Tokyo"), ("Sydney", "Australia/Sydney"),
        ("Paris", "Europe/Paris"), ("London", "Europe/London"), ("New York", "America/New_York")
    ]

    var body: some View {
        NavigationView {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                List {
                    Section {
                        Text(ctx.date, format: .dateTime.hour().minute().second())
                            .font(.system(size: 64, weight: .thin)).monospacedDigit()
                            .frame(maxWidth: .infinity)
                            .secretEntry(onSecretCode)
                    }
                    ForEach(zones, id: \.0) { z in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(offset(z.1, ctx.date)).font(.caption).foregroundColor(.secondary)
                                Text(z.0).font(.title2)
                            }
                            Spacer()
                            Text(time(z.1, ctx.date)).font(.system(size: 44, weight: .light)).monospacedDigit()
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Giờ thế giới")
        }
    }

    private func time(_ tz: String, _ d: Date) -> String {
        let f = DateFormatter(); f.timeZone = TimeZone(identifier: tz); f.dateFormat = "HH:mm"
        return f.string(from: d)
    }
    private func offset(_ tz: String, _ d: Date) -> String {
        let diff = (TimeZone(identifier: tz)!.secondsFromGMT(for: d) - TimeZone.current.secondsFromGMT(for: d)) / 3600
        return diff == 0 ? "Hôm nay, +0 giờ" : "Hôm nay, \(diff > 0 ? "+" : "")\(diff) giờ"
    }
}
