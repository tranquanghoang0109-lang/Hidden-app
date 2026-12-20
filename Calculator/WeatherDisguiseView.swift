import SwiftUI

/// Nguỵ trang Thời tiết (số liệu giả, đổi theo ngày cho tự nhiên).
struct WeatherDisguiseView: View {
    var onSecretCode: () -> Void
    @AppStorage("weatherCity") private var city = "Hà Nội"

    private var seed: Int { Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1 }
    private var temp: Int { 24 + seed % 8 }
    private let conds = [("Nhiều mây", "cloud.sun.fill"), ("Nắng", "sun.max.fill"), ("Mưa rào", "cloud.rain.fill"), ("Có mây", "cloud.fill")]
    private var cond: (String, String) { conds[seed % conds.count] }
    private let days = ["Hôm nay", "T2", "T3", "T4", "T5", "T6", "T7", "CN"]

    var body: some View {
        ScrollView {
            VStack(spacing: 6) {
                Text(city).font(.system(size: 34))
                Text("\(temp)°").font(.system(size: 96, weight: .thin))
                    .secretEntry(onSecretCode)
                Text(cond.0).font(.title3)
                Text("C:\(temp + 4)°  T:\(temp - 3)°").font(.title3)
            }
            .padding(.top, 60).padding(.bottom, 30)

            VStack(alignment: .leading) {
                Text("DỰ BÁO HẰNG GIỜ").font(.caption).opacity(0.7)
                Divider().background(Color.white.opacity(0.4))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24) {
                        ForEach(0..<12, id: \.self) { h in
                            let hour = (Calendar.current.component(.hour, from: Date()) + h) % 24
                            VStack(spacing: 10) {
                                Text(h == 0 ? "Bây giờ" : "\(hour) giờ").font(.caption)
                                Image(systemName: conds[(seed + h / 3) % conds.count].1).symbolRenderingMode(.multicolor)
                                Text("\(temp + (h < 6 ? h / 2 : 3 - (h - 6) / 2))°")
                            }
                        }
                    }
                }
            }
            .padding().background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)

            VStack(alignment: .leading, spacing: 12) {
                Text("DỰ BÁO 8 NGÀY").font(.caption).opacity(0.7)
                ForEach(0..<8, id: \.self) { i in
                    HStack {
                        Text(days[i]).frame(width: 80, alignment: .leading)
                        Image(systemName: conds[(seed + i) % conds.count].1).symbolRenderingMode(.multicolor)
                        Spacer()
                        Text("\(temp - 3 + i % 2)°").opacity(0.7)
                        Capsule().fill(LinearGradient(colors: [.green, .yellow, .orange], startPoint: .leading, endPoint: .trailing)).frame(width: 90, height: 5)
                        Text("\(temp + 4 - i % 3)°")
                    }
                }
            }
            .padding().background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 16)).padding()
        }
        .foregroundColor(.white)
        .background(LinearGradient(colors: [Color(red: 0.2, green: 0.45, blue: 0.85), Color(red: 0.45, green: 0.65, blue: 0.95)],
                                   startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }
}
