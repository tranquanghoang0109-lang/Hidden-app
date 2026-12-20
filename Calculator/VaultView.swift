import SwiftUI
import PhotosUI

/// Kho bí mật: ảnh, ghi chú và cài đặt (chỉ vào được sau khi nhập đúng mật khẩu).
struct VaultView: View {
    var mode: VaultMode = .real
    var onClose: () -> Void
    var body: some View {
        TabView {
            if mode == .real {
                HideAppsView(onClose: onClose).tabItem { Label("Ẩn app", systemImage: "eye.slash") }
            }
            PhotosVaultView(onClose: onClose).tabItem { Label("Ảnh", systemImage: "photo.on.rectangle") }
            NotesVaultView(onClose: onClose).tabItem { Label("Ghi chú", systemImage: "note.text") }
            SettingsVaultView(mode: mode, onClose: onClose).tabItem { Label("Cài đặt", systemImage: "gearshape") }
        }
    }
}

// MARK: - Ảnh
struct PhotosVaultView: View {
    var onClose: () -> Void
    @EnvironmentObject var vault: VaultStore
    @State private var picks: [PhotosPickerItem] = []
    @State private var viewing: SecretPhoto?
    private let cols = [GridItem(.adaptive(minimum: 100), spacing: 2)]

    var body: some View {
        NavigationView {
            ScrollView {
                if vault.photos.isEmpty {
                    Text("Chưa có ảnh. Bấm + để thêm ảnh từ Thư viện.")
                        .foregroundColor(.secondary).padding(.top, 80)
                }
                LazyVGrid(columns: cols, spacing: 2) {
                    ForEach(vault.photos) { p in
                        Thumb(url: p.url)
                            .onTapGesture { viewing = p }
                    }
                }
            }
            .navigationTitle("Ảnh bí mật")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Khoá lại", action: onClose) }
                ToolbarItem(placement: .navigationBarTrailing) {
                    PhotosPicker(selection: $picks, matching: .images) { Image(systemName: "plus") }
                }
            }
            .onChange(of: picks) { items in
                Task {
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self) {
                            let jpg = UIImage(data: data)?.jpegData(compressionQuality: 0.9) ?? data
                            vault.addPhoto(jpg)
                        }
                    }
                    picks = []
                }
            }
            .sheet(item: $viewing) { p in PhotoDetail(photo: p) }
        }
    }
}

struct Thumb: View {
    let url: URL
    var body: some View {
        Color.gray.opacity(0.2)
            .aspectRatio(1, contentMode: .fit)
            .overlay(
                Group {
                    if let img = UIImage(contentsOfFile: url.path)?.preparingThumbnail(of: CGSize(width: 300, height: 300)) {
                        Image(uiImage: img).resizable().scaledToFill()
                    }
                }
            )
            .clipped()
    }
}

struct PhotoDetail: View {
    let photo: SecretPhoto
    @EnvironmentObject var vault: VaultStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirm = false
    var body: some View {
        NavigationView {
            Group {
                if let img = UIImage(contentsOfFile: photo.url.path) {
                    Image(uiImage: img).resizable().scaledToFit()
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Đóng") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Lưu lại vào Thư viện ảnh") {
                            if let img = UIImage(contentsOfFile: photo.url.path) {
                                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                            }
                        }
                        Button("Xoá ảnh", role: .destructive) { confirm = true }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
            .confirmationDialog("Xoá ảnh này khỏi kho?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Xoá", role: .destructive) { vault.delete(photo); dismiss() }
            }
        }
    }
}

// MARK: - Ghi chú
struct NotesVaultView: View {
    var onClose: () -> Void
    @EnvironmentObject var vault: VaultStore
    @State private var editing: SecretNote?

    var body: some View {
        NavigationView {
            List {
                ForEach(vault.notes) { n in
                    Button { editing = n } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(n.title.isEmpty ? "Không tiêu đề" : n.title).font(.headline)
                            Text(n.date, style: .date).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                .onDelete { vault.deleteNotes(at: $0) }
            }
            .overlay { if vault.notes.isEmpty { Text("Chưa có ghi chú.").foregroundColor(.secondary) } }
            .navigationTitle("Ghi chú bí mật")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Khoá lại", action: onClose) }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { editing = SecretNote(title: "", body: "") } label: { Image(systemName: "square.and.pencil") }
                }
            }
            .sheet(item: $editing) { n in NoteEditor(note: n) }
        }
    }
}

struct NoteEditor: View {
    @State var note: SecretNote
    @EnvironmentObject var vault: VaultStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationView {
            VStack(alignment: .leading) {
                TextField("Tiêu đề", text: $note.title).font(.title2.bold())
                TextEditor(text: $note.body)
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Huỷ") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") { vault.save(note); dismiss() }
                        .disabled(note.title.isEmpty && note.body.isEmpty)
                }
            }
        }
    }
}

// MARK: - Cài đặt
struct SettingsVaultView: View {
    var mode: VaultMode = .real
    var onClose: () -> Void
    @State private var decoyCode = ""
    @State private var decoyMsg: String?
    @State private var newCode = ""
    @State private var saved = false
    @AppStorage("faceIDEnabled") private var faceID = false
    @AppStorage("disguise") private var disguise = Disguise.calculator.rawValue
    @AppStorage("iconName") private var icon = Disguise.calculator.rawValue
    @AppStorage("weatherCity") private var city = "Hà Nội"

    private var current: Disguise { Disguise(rawValue: disguise) ?? .calculator }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Màn hình nguỵ trang"), footer: Text("Cách mở kho: " + current.howToOpen)) {
                    Picker("Kiểu", selection: $disguise) {
                        ForEach(Disguise.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                    .onChange(of: disguise) { d in icon = d }   // đổi icon theo màn hình
                    if current == .weather { TextField("Tên thành phố", text: $city) }
                }
                Section(header: Text("Icon trên màn hình chính"),
                        footer: Text("Tên dưới icon luôn là \"Máy tính\" (iOS không cho đổi tên khi đang chạy).")) {
                    Picker("Icon", selection: $icon) {
                        ForEach(Disguise.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                    .onChange(of: icon) { i in
                        let name = Disguise(rawValue: i)?.iconName
                        if UIApplication.shared.alternateIconName != name { UIApplication.shared.setAlternateIconName(name) }
                    }
                }
                if mode == .real {
                    Section(header: Text("Bảo mật")) {
                        Toggle("Cho phép mở bằng Face ID", isOn: $faceID)
                        SecureField("Mật khẩu mới (4–8 số)", text: $newCode).keyboardType(.numberPad)
                        Button(saved ? "Đã đổi mật khẩu ✓" : "Đổi mật khẩu") { Passcode.set(newCode); newCode = ""; saved = true }
                            .disabled(newCode.count < 4 || newCode.count > 8 || !newCode.allSatisfy(\.isNumber) || Passcode.isDecoy(newCode))
                    }
                    Section(header: Text("Mật khẩu giả"),
                            footer: Text("Bị ép mở app thì nhập mật khẩu giả: app mở ra một kho giả riêng, trông y như thật, không có tab Ẩn app và không thấy đồ trong kho thật. Bạn nên cất vài ảnh, ghi chú bình thường vào kho giả cho tự nhiên.")) {
                        SecureField(Passcode.decoyIsSet ? "Đổi mật khẩu giả (4–8 số)" : "Đặt mật khẩu giả (4–8 số)", text: $decoyCode).keyboardType(.numberPad)
                        Button("Lưu mật khẩu giả") {
                            decoyMsg = Passcode.setDecoy(decoyCode) ? "Đã lưu mật khẩu giả ✓" : "Phải khác mật khẩu thật"
                            decoyCode = ""
                        }
                        .disabled(decoyCode.count < 4 || decoyCode.count > 8 || !decoyCode.allSatisfy(\.isNumber))
                        if Passcode.decoyIsSet {
                            Button("Tắt mật khẩu giả", role: .destructive) { Passcode.removeDecoy(); decoyMsg = "Đã tắt" }
                        }
                        if let m = decoyMsg { Text(m).font(.footnote).foregroundColor(.secondary) }
                    }
                }
                Section(footer: Text("Ảnh và ghi chú chỉ nằm trên máy này, không sao lưu lên iCloud. Xoá app là mất hết, nên đừng xoá app khi còn đồ trong kho.")) { EmptyView() }
            }
            .navigationTitle("Cài đặt")
            .toolbar { Button("Khoá lại", action: onClose) }
        }
    }
}
