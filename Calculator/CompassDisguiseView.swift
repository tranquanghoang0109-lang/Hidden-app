import SwiftUI
import CoreMotion

/// Nguỵ trang La bàn: dùng cảm biến từ trường thật (không cần quyền vị trí).
struct CompassDisguiseView: View {
    var onSecretCode: () -> Void
    @StateObject private var m = Heading()

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width - 32, 380)
            VStack(spacing: 0) {
                Spacer()
                ZStack {
                    CompassDial(heading: m.degrees, size: size)
                    // Vạch chỉ hướng đứng yên ở trên cùng
                    Capsule().fill(Color.white).frame(width: 4, height: size * 0.17)
                        .offset(y: -size * 0.45)
                    crosshair(size)
                }
                .frame(width: size, height: size * 1.08)
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(Int(m.degrees) % 360)°").monospacedDigit()
                    Text(dir)
                }
                .font(.system(size: 66, weight: .thin))
                .secretEntry(onSecretCode)
                Text(m.available ? "Bắc từ" : "Không có cảm biến la bàn")
                    .font(.body).foregroundColor(.secondary)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
        .foregroundColor(.white)
        .background(Color.black.ignoresSafeArea())
        .onAppear { m.start() }
        .onDisappear { m.stop() }
    }

    private func crosshair(_ size: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color.white.opacity(0.1)).frame(width: size * 0.22, height: size * 0.22)
            Rectangle().fill(Color.white.opacity(0.6)).frame(width: 0.8, height: size * 0.36)
            Rectangle().fill(Color.white.opacity(0.6)).frame(width: size * 0.36, height: 0.8)
        }
    }

    private var dir: String {
        ["B", "ĐB", "Đ", "ĐN", "N", "TN", "T", "TB"][Int((m.degrees + 22.5) / 45) % 8]
    }
}

/// Mặt la bàn: vạch chia, số độ và bốn hướng, xoay ngược với hướng máy
private struct CompassDial: View {
    let heading: Double
    let size: CGFloat

    var body: some View {
        ZStack {
            DialTicks()
            ForEach(0..<12, id: \.self) { i in
                Text("\(i * 30)")
                    .font(.system(size: size * 0.048))
                    .rotationEffect(.degrees(heading - Double(i) * 30))    // giữ chữ đứng thẳng
                    .offset(y: -size * 0.465)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
            ForEach(Array(["B", "Đ", "N", "T"].enumerated()), id: \.offset) { i, s in
                Text(s)
                    .font(.system(size: size * 0.088, weight: .medium))
                    .rotationEffect(.degrees(heading - Double(i) * 90))
                    .offset(y: -size * 0.27)
                    .rotationEffect(.degrees(Double(i) * 90))
            }
            Triangle().fill(Color.red)
                .frame(width: size * 0.05, height: size * 0.045)
                .offset(y: -size * 0.425)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-heading))
    }
}

private struct DialTicks: View {
    var body: some View {
        Canvas { ctx, s in
            let c = CGPoint(x: s.width / 2, y: s.height / 2)
            let outer = s.width * 0.4
            for deg in stride(from: 0, to: 360, by: 2) {
                let major = deg % 30 == 0
                let inner = outer - s.width * 0.06
                let a = Double(deg) * .pi / 180
                let dx = CGFloat(sin(a)), dy = CGFloat(-cos(a))
                var p = Path()
                p.move(to: CGPoint(x: c.x + dx * inner, y: c.y + dy * inner))
                p.addLine(to: CGPoint(x: c.x + dx * outer, y: c.y + dy * outer))
                ctx.stroke(p, with: .color(.white.opacity(major ? 1 : 0.45)), lineWidth: major ? 2.4 : 1)
            }
        }
    }
}

private struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

final class Heading: ObservableObject {
    @Published var degrees: Double = 0
    @Published var available = true
    private let mm = CMMotionManager()

    func start() {
        guard mm.isDeviceMotionAvailable,
              CMMotionManager.availableAttitudeReferenceFrames().contains(.xMagneticNorthZVertical) else {
            available = false
            return
        }
        mm.deviceMotionUpdateInterval = 1 / 30
        mm.startDeviceMotionUpdates(using: .xMagneticNorthZVertical, to: .main) { [weak self] d, _ in
            guard let d else { return }
            // yaw = 0 là lúc CẠNH PHẢI máy chỉ hướng bắc, tức đầu máy đang chỉ hướng tây (270°)
            let deg = 270 - d.attitude.yaw * 180 / .pi
            self?.degrees = (deg + 720).truncatingRemainder(dividingBy: 360)
        }
    }
    func stop() { mm.stopDeviceMotionUpdates() }
}
