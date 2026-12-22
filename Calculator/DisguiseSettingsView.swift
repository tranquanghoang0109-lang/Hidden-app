import SwiftUI

/// Phần "Nguỵ trang" trong Cài đặt: chọn một kiểu là đổi cùng lúc
/// màn hình nguỵ trang + icon trên màn hình chính, kèm hướng dẫn đổi luôn tên dưới icon.
struct DisguiseSection: View {
    @AppStorage("disguise") private var disguise = Disguise.calculator.rawValue
    @AppStorage("weatherCity") private var city = "Hà Nội"
    @State private var showNameGuide = false

    private var current: Disguise { Disguise(rawValue: disguise) ?? .calculator }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        Section(header: Text("Nguỵ trang"),
                footer: Text("Cách mở kho: " + current.howToOpen)) {
            LazyVGrid(columns: columns, spacing: 18) {
                ForEach(Disguise.allCases) { d in
                    Button { choose(d) } label: { tile(d) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 10)
            .onAppear { current.applyIcon() }   // giữ icon khớp với kiểu đang chọn
            if current == .weather { TextField("Tên thành phố", text: $city) }
        }

        Section(header: Text("Tên dưới icon"), footer: Text(nameFooter)) {
            if current.name == Disguise.installedName {
                Label("Tên đã khớp: “\(current.name)”", systemImage: "checkmark.circle")
                    .foregroundColor(.secondary)
            } else {
                Button { showNameGuide = true } label: {
                    Label("Hiện tên “\(current.name)” trên màn hình chính", systemImage: "textformat")
                }
                .sheet(isPresented: $showNameGuide) { HomeNameGuideView(disguise: current) }
            }
        }
    }

    private var nameFooter: String {
        if current.name == Disguise.installedName {
            return "Nếu trước đó bạn đã tạo lối tắt mang tên khác, hãy xoá lối tắt đó và kéo icon gốc từ Thư viện ứng dụng ra lại màn hình chính."
        }
        return "Tên hiện tại là “\(Disguise.installedName)”. iOS chỉ cho app tự đổi icon, không cho tự đổi tên. Có 2 cách để hiện chữ “\(current.name)”: tạo lối tắt theo hướng dẫn ở trên (khoảng 1 phút), hoặc trên máy Mac chạy DoiTen.command, chọn “\(current.name)” rồi cài đè để đổi hẳn tên gốc mà vẫn giữ dữ liệu."
    }

    private func tile(_ d: Disguise) -> some View {
        VStack(spacing: 6) {
            Image(d.previewImage)
                .resizable()
                .scaledToFit()
                .frame(width: 62, height: 62)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(3)
                .overlay(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .stroke(current == d ? Color.accentColor : .clear, lineWidth: 2.5)
                )
            Text(d.name)
                .font(.footnote)
                .foregroundColor(current == d ? .accentColor : .primary)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private func choose(_ d: Disguise) {
        guard d != current else { return }
        disguise = d.rawValue
        d.applyIcon()
    }
}

/// Hướng dẫn từng bước để màn hình chính hiện đúng tên của kiểu nguỵ trang.
struct HomeNameGuideView: View {
    let disguise: Disguise
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var iconFile: URL?

    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(disguise.previewImage)
                            .resizable().scaledToFit()
                            .frame(width: 58, height: 58)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(disguise.name).font(.headline)
                            Text("Màn hình chính sẽ hiện icon và tên này").font(.footnote).foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(header: Text("Bước 1 · Lưu icon")) {
                    if let url = iconFile {
                        ShareLink(item: url, preview: SharePreview(disguise.name, image: Image(disguise.previewImage))) {
                            Label("Lưu icon “\(disguise.name)”", systemImage: "square.and.arrow.down")
                        }
                    }
                    step("Chọn “Lưu hình ảnh” (vào app Ảnh) hoặc “Lưu vào Tệp”.")
                }

                Section(header: Text("Bước 2 · Tạo lối tắt")) {
                    Button {
                        if let url = URL(string: "shortcuts://create-shortcut") { openURL(url) }
                    } label: {
                        Label("Mở app Phím tắt", systemImage: "arrow.up.forward.app")
                    }
                    step("Bấm “Thêm tác vụ”, gõ tìm “Mở ứng dụng” rồi chọn nó.")
                    step("Chạm chữ “Ứng dụng” màu xanh, chọn app này (tên “\(Disguise.installedName)”, icon \(disguise.name)).")
                    step("Bấm tên lối tắt ở trên cùng (hoặc nút Chia sẻ) → “Thêm vào Màn hình chính”.")
                    step("Chạm vào icon nhỏ → “Chọn ảnh” hoặc “Chọn tệp” → chọn icon vừa lưu.")
                    step("Sửa tên thành “\(disguise.name)” rồi bấm “Thêm”.")
                }

                Section(header: Text("Bước 3 · Cất icon gốc")) {
                    step("Nhấn giữ icon gốc của app → “Xoá ứng dụng” → chọn “Xoá khỏi Màn hình chính”. App vẫn nằm trong Thư viện ứng dụng, dữ liệu còn nguyên.")
                    Text("Ở bước xác nhận, đừng chọn “Xoá ứng dụng”: làm vậy là xoá app và mất hết ảnh, ghi chú trong kho.")
                        .font(.subheadline)
                        .foregroundColor(.red)
                }

                Section(footer: Text("Xong thì nên xoá ảnh icon vừa lưu trong app Ảnh (cả trong “Đã xoá gần đây”). Lần sau đổi sang kiểu nguỵ trang khác: xoá lối tắt cũ rồi làm lại các bước trên với kiểu mới.")) {
                    EmptyView()
                }
            }
            .navigationTitle("Đổi tên trên màn hình chính")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Xong") { dismiss() } }
            }
            .onAppear(perform: writeIconFile)
        }
    }

    private func step(_ text: String) -> some View {
        Text(text).font(.subheadline)
    }

    /// Ghi icon ra một tệp PNG tạm để chia sẻ / lưu
    private func writeIconFile() {
        guard iconFile == nil,
              let data = UIImage(named: disguise.previewImage)?.pngData() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(disguise.name).png")
        if (try? data.write(to: url, options: .atomic)) != nil { iconFile = url }
    }
}
