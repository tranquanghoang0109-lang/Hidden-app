import SwiftUI

/// Nguỵ trang Thời tiết. Số liệu là GIẢ, tính theo ngày giờ cho tự nhiên và không đổi giữa các lần mở.
struct WeatherDisguiseView: View {
    var onSecretCode: () -> Void
    @AppStorage("weatherCity") private var city = "Hà Nội"

    private struct Sky { let text: String; let day: String; let night: String }
    private let skies = [
        Sky(text: "Có mây rải rác", day: "cloud.sun.fill", night: "cloud.moon.fill"),
        Sky(text: "Trời quang", day: "sun.max.fill", night: "moon.stars.fill"),
        Sky(text: "Mưa rào", day: "cloud.rain.fill", night: "cloud.rain.fill"),
        Sky(text: "Nhiều mây", day: "cloud.fill", night: "cloud.fill"),
    ]
    /// Nhiệt độ trung bình từng tháng (miền Bắc Việt Nam)
    private let monthMean = [17, 18, 21, 25, 28, 30, 30, 29, 28, 26, 22, 18]

    private var cal: Calendar { Calendar.current }
    private func isNight(_ hour: Int) -> Bool { hour < 6 || hour >= 18 }

    private func dayNumber(_ d: Date) -> Int { cal.ordinality(of: .day, in: .era, for: d) ?? 0 }
    private func sky(_ d: Date) -> Sky { skies[(dayNumber(d) / 2) % skies.count] }
    private func low(_ d: Date) -> Int { monthMean[cal.component(.month, from: d) - 1] - 4 + dayNumber(d) % 3 }
    private func high(_ d: Date) -> Int { monthMean[cal.component(.month, from: d) - 1] + 3 + dayNumber(d) % 4 }
    /// Lạnh nhất khoảng 3 giờ sáng, nóng nhất khoảng 15 giờ
    private func temp(_ d: Date) -> Int {
        let h = Double(cal.component(.hour, from: d))
        let k = (1 - cos((h - 3) / 24 * 2 * Double.pi)) / 2
        return Int((Double(low(d)) + Double(high(d) - low(d)) * k).rounded())
    }

    var body: some View {
        let now = Date()
        let night = isNight(cal.component(.hour, from: now))
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                header(now)
                hourly(now)
                daily(now)
                tiles(now)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
        .foregroundColor(.white)
        .background(background(night: night).ignoresSafeArea())
    }

    private func header(_ now: Date) -> some View {
        VStack(spacing: 0) {
            Text(city).font(.system(size: 34, weight: .regular))
            Text("\(temp(now))°")
                .font(.system(size: 100, weight: .thin))
                .padding(.leading, 26)          // bù cho dấu độ để số nằm giữa
                .secretEntry(onSecretCode)
            Text(sky(now).text).font(.title3.weight(.medium)).opacity(0.9)
            Text("C:\(high(now))°  T:\(low(now))°").font(.title3.weight(.medium))
        }
        .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
        .padding(.top, 44)
        .padding(.bottom, 30)
    }

    private func hourly(_ now: Date) -> some View {
        card("DỰ BÁO HẰNG GIỜ", "clock") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 26) {
                    ForEach(0..<24, id: \.self) { i in
                        let t = now.addingTimeInterval(Double(i) * 3600)
                        let h = cal.component(.hour, from: t)
                        VStack(spacing: 12) {
                            Text(i == 0 ? "Bây giờ" : "\(h) giờ").font(.subheadline.weight(.semibold))
                            icon(isNight(h) ? sky(t).night : sky(t).day)
                            Text("\(temp(t))°").font(.title3.weight(.medium))
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func daily(_ now: Date) -> some View {
        let days = (0..<10).compactMap { cal.date(byAdding: .day, value: $0, to: now) }
        let minT = days.map { low($0) }.min() ?? 0
        let maxT = days.map { high($0) }.max() ?? 1
        return card("DỰ BÁO 10 NGÀY", "calendar") {
            VStack(spacing: 10) {
                ForEach(Array(days.enumerated()), id: \.offset) { i, d in
                    if i > 0 { Divider().overlay(Color.white.opacity(0.2)) }
                    HStack(spacing: 10) {
                        Text(i == 0 ? "Hôm nay" : weekday(d)).frame(width: 82, alignment: .leading)
                        icon(sky(d).day)
                        Text("\(low(d))°").opacity(0.6).frame(width: 38, alignment: .trailing)
                        RangeBar(low: low(d), high: high(d), minT: minT, maxT: maxT, now: i == 0 ? temp(now) : nil)
                            .frame(height: 5)
                        Text("\(high(d))°").frame(width: 38, alignment: .trailing)
                    }
                    .font(.title3.weight(.medium))
                }
            }
        }
    }

    private func tiles(_ now: Date) -> some View {
        let n = dayNumber(now)
        let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: cols, spacing: 12) {
            tile("CẢM NHẬN", "thermometer.medium", "\(temp(now) + 2)°", "Độ ẩm làm trời có vẻ ấm hơn.")
            tile("ĐỘ ẨM", "humidity.fill", "\(62 + n % 25)%", "Điểm sương hiện là \(max(temp(now) - 5, 5))°.")
            tile("GIÓ", "wind", "\(6 + n % 12) km/h", "Hướng Đông Nam.")
            tile("TẦM NHÌN", "eye.fill", "\(8 + n % 8) km", "Tầm nhìn tốt.")
        }
    }

    // MARK: - Thành phần

    private func icon(_ name: String) -> some View {
        Image(systemName: name).symbolRenderingMode(.multicolor).font(.title3).frame(width: 32, height: 26)
    }

    private func card<C: View>(_ title: String, _ symbol: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.caption.weight(.semibold)).opacity(0.65)
            Divider().overlay(Color.white.opacity(0.2))
            content()
        }
        .padding(16)
        .background(panel)
    }

    private func tile(_ title: String, _ symbol: String, _ value: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol).font(.caption.weight(.semibold)).opacity(0.65)
            Text(value).font(.system(size: 34, weight: .regular)).lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 0)
            Text(note).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 158, alignment: .topLeading)
        .background(panel)
    }

    private var panel: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(Color.white.opacity(0.13))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 0.5))
    }

    private func background(night: Bool) -> LinearGradient {
        let colors = night
            ? [Color(red: 0.04, green: 0.06, blue: 0.18), Color(red: 0.16, green: 0.20, blue: 0.42)]
            : [Color(red: 0.16, green: 0.42, blue: 0.80), Color(red: 0.42, green: 0.66, blue: 0.92)]
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private func weekday(_ d: Date) -> String {
        ["CN", "Th 2", "Th 3", "Th 4", "Th 5", "Th 6", "Th 7"][cal.component(.weekday, from: d) - 1]
    }
}

/// Thanh nhiệt độ thấp – cao trong ngày, so với cả 10 ngày
private struct RangeBar: View {
    let low: Int, high: Int, minT: Int, maxT: Int
    let now: Int?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let span = CGFloat(max(maxT - minT, 1))
            let start = CGFloat(low - minT) / span * w
            let end = CGFloat(high - minT) / span * w
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.18))
                Capsule()
                    .fill(LinearGradient(colors: [.cyan, .green, .yellow, .orange], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(end - start, 6))
                    .offset(x: start)
                if let now {
                    Circle().fill(Color.white).frame(width: 7, height: 7)
                        .offset(x: CGFloat(now - minT) / span * w - 3.5)
                }
            }
        }
    }
}
