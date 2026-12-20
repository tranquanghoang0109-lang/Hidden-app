import SwiftUI
import CoreMotion

/// Nguỵ trang La bàn: dùng cảm biến từ trường thật (không cần quyền vị trí).
struct CompassDisguiseView: View {
    var onSecretCode: () -> Void
    @StateObject private var m = Heading()

    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            ZStack {
                ForEach(0..<72, id: \.self) { i in
                    Rectangle().fill(i % 6 == 0 ? Color.white : Color.gray)
                        .frame(width: i % 6 == 0 ? 3 : 1, height: i % 6 == 0 ? 18 : 10)
                        .offset(y: -140).rotationEffect(.degrees(Double(i) * 5))
                }
                ForEach(Array(["B", "Đ", "N", "T"].enumerated()), id: \.offset) { i, s in
                    Text(s).font(.title2.bold()).foregroundColor(i == 0 ? .red : .white)
                        .rotationEffect(.degrees(m.degrees)) // giữ chữ đứng thẳng
                        .offset(y: -110).rotationEffect(.degrees(Double(i) * 90))
                }
            }
            .rotationEffect(.degrees(-m.degrees))
            .overlay(Rectangle().fill(Color.red).frame(width: 3, height: 40).offset(y: -160))
            .frame(width: 320, height: 320)

            Text("\(Int(m.degrees))° \(dir)")
                .font(.system(size: 56, weight: .light)).monospacedDigit()
                .secretEntry(onSecretCode)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .foregroundColor(.white)
        .background(Color.black.ignoresSafeArea())
        .onAppear { m.start() }
        .onDisappear { m.stop() }
    }

    private var dir: String {
        ["B", "ĐB", "Đ", "ĐN", "N", "TN", "T", "TB"][Int((m.degrees + 22.5) / 45) % 8]
    }
}

final class Heading: ObservableObject {
    @Published var degrees: Double = 0
    private let mm = CMMotionManager()
    func start() {
        guard mm.isDeviceMotionAvailable else { return }
        mm.deviceMotionUpdateInterval = 1 / 30
        mm.startDeviceMotionUpdates(using: .xMagneticNorthZVertical, to: .main) { [weak self] d, _ in
            guard let d else { return }
            var deg = -d.attitude.yaw * 180 / .pi
            if deg < 0 { deg += 360 }
            self?.degrees = deg
        }
    }
    func stop() { mm.stopDeviceMotionUpdates() }
}
