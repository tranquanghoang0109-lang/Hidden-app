import SwiftUI

/// Màn hình nguỵ trang kiểu "Ghi chú".
/// Gõ mật khẩu vào ô Tìm kiếm rồi bấm Enter (Tìm) để vào Kho bí mật.
struct NotesDisguiseView: View {
    var onSecretCode: () -> Void
    @State private var search = ""
    @AppStorage("fakeNotes") private var fakeNotesRaw = "Đi chợ: trứng, sữa, rau\nHọp nhóm thứ Hai 9h\nÝ tưởng quà sinh nhật\nMật khẩu wifi nhà: hỏi mẹ"

    private var notes: [String] { fakeNotesRaw.components(separatedBy: "\n").filter { !$0.isEmpty } }

    var body: some View {
        NavigationView {
            List {
                ForEach(notes.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(notes[i]).font(.headline).lineLimit(1)
                        Text("Hôm qua").font(.caption).foregroundColor(.secondary)
                    }
                }
                .onDelete { idx in
                    var n = notes; n.remove(atOffsets: idx); fakeNotesRaw = n.joined(separator: "\n")
                }
            }
            .navigationTitle("Ghi chú")
            .searchable(text: $search, prompt: "Tìm kiếm")
            .onSubmit(of: .search) {
                if Passcode.check(search) { search = ""; onSecretCode() }
            }
            .toolbar {
                Button { fakeNotesRaw += "\nGhi chú mới" } label: { Image(systemName: "square.and.pencil") }
            }
        }
    }
}
