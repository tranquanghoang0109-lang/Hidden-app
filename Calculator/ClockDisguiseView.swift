import SwiftUI

/// Nguỵ trang Đồng hồ: giờ thế giới và bấm giờ, cả hai đều chạy thật.
struct ClockDisguiseView: View {
    var onSecretCode: () -> Void

    var body: some View {
        TabView {
            WorldClockTab(onSecretCode: onSecretCode)
                .tabItem { Label("Giờ thế giới", systemImage: "globe") }
            StopwatchTab()
                .tabItem { Label("Bấm giờ", systemImage: "stopwatch.fill") }
        }
        .tint(.orange)
    }
}

private struct WorldClockTab: View {
    var onSecretCode: () -> Void
    private let zones: [(String, String)] = [
        ("Hà Nội", "Asia/Ho_Chi_Minh"), ("Tokyo", "Asia/Tokyo"), ("Sydney", "Australia/Sydney"),
        ("Paris", "Europe/Paris"), ("London", "Europe/London"), ("New York", "America/New_York")
    ]

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                List {
                    Text(text("HH:mm:ss", .current, ctx.date))
                        .font(.system(size: 72, weight: .thin)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .secretEntry(onSecretCode)
                        .listRowSeparator(.hidden)
                    ForEach(zones, id: \.0) { z in
                        row(z.0, TimeZone(identifier: z.1) ?? .current, ctx.date)
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Giờ thế giới")
        }
    }

    private func row(_ city: String, _ tz: TimeZone, _ now: Date) -> some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
                Text(offset(tz, now)).font(.subheadline).foregroundColor(.secondary)
                Text(city).font(.title2)
            }
            Spacer()
            Text(text("HH:mm", tz, now)).font(.system(size: 56, weight: .light)).monospacedDigit()
        }
        .padding(.vertical, 4)
    }

    private func text(_ format: String, _ tz: TimeZone, _ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = tz
        f.dateFormat = format
        return f.string(from: d)
    }

    private func offset(_ tz: TimeZone, _ d: Date) -> String {
        let minutes = (tz.secondsFromGMT(for: d) - TimeZone.current.secondsFromGMT(for: d)) / 60
        let there = text("yyyyMMdd", tz, d), here = text("yyyyMMdd", .current, d)
        let day = there == here ? "Hôm nay" : (there > here ? "Ngày mai" : "Hôm qua")
        let sign = minutes < 0 ? "-" : "+"
        let h = abs(minutes) / 60, m = abs(minutes) % 60
        return m == 0 ? "\(day), \(sign)\(h) giờ" : "\(day), \(sign)\(h):\(String(format: "%02d", m)) giờ"
    }
}

private struct StopwatchTab: View {
    @State private var startedAt: Date?
    @State private var saved: TimeInterval = 0
    @State private var laps: [TimeInterval] = []     // tổng thời gian lúc bấm từng vòng

    private var running: Bool { startedAt != nil }
    private func elapsed(_ now: Date) -> TimeInterval { saved + (startedAt.map { max(now.timeIntervalSince($0), 0) } ?? 0) }

    var body: some View {
        VStack(spacing: 0) {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !running)) { ctx in
                Text(format(elapsed(ctx.date)))
                    .font(.system(size: 84, weight: .thin)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, maxHeight: 300)
            }
            .padding(.horizontal)

            HStack {
                round(running || saved == 0 ? "Vòng" : "Đặt lại", .gray) {
                    if running { laps.append(elapsed(Date())) } else { saved = 0; laps = [] }
                }
                .disabled(!running && saved == 0)
                .opacity(!running && saved == 0 ? 0.5 : 1)
                Spacer()
                round(running ? "Dừng" : "Bắt đầu", running ? .red : .green) {
                    if running { saved = elapsed(Date()); startedAt = nil } else { startedAt = Date() }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)

            List {
                ForEach(Array(laps.indices.reversed()), id: \.self) { i in
                    HStack {
                        Text("Vòng \(i + 1)")
                        Spacer()
                        Text(format(laps[i] - (i > 0 ? laps[i - 1] : 0))).monospacedDigit()
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    private func round(_ title: String, _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.callout)
                .foregroundColor(color == .gray ? .white : color)
                .frame(width: 80, height: 80)
                .background(Circle().fill(color.opacity(0.25)))
                .padding(3)
                .overlay(Circle().stroke(color.opacity(0.25), lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private func format(_ t: TimeInterval) -> String {
        let c = Int(t * 100)
        let h = c / 360_000
        let tail = String(format: "%02d:%02d,%02d", c / 6000 % 60, c / 100 % 60, c % 100)
        return h > 0 ? "\(h):" + tail : tail
    }
}
