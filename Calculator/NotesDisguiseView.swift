import SwiftUI

struct FakeNote: Codable, Identifiable, Hashable {
    var id = UUID()
    var text: String
    var date: Date

    private var lines: [String] {
        text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
    var title: String { lines.first ?? "Ghi chú mới" }
    var snippet: String { lines.dropFirst().first ?? "Không có nội dung khác" }
}

/// Nguỵ trang Ghi chú: xem, viết, sửa, xoá được như app thật.
/// Gõ mật khẩu vào ô Tìm kiếm rồi bấm Enter (Tìm) để vào Kho bí mật.
struct NotesDisguiseView: View {
    var onSecretCode: () -> Void
    @State private var search = ""
    @State private var notes: [FakeNote] = []
    @State private var path: [UUID] = []
    @AppStorage("fakeNotesV2") private var stored = Data()

    private let accent = Color(red: 1.0, green: 0.76, blue: 0.13)

    private var shown: [FakeNote] {
        let all = notes.sorted { $0.date > $1.date }
        // Đang gõ toàn số (có thể là mật khẩu) thì cứ lọc như bình thường, không báo gì
        return search.isEmpty ? all : all.filter { $0.text.localizedCaseInsensitiveContains(search) }
    }
    private var today: [FakeNote] { shown.filter { Calendar.current.isDateInToday($0.date) } }
    private var earlier: [FakeNote] { shown.filter { !Calendar.current.isDateInToday($0.date) } }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                group("Hôm nay", today)
                group("Trước đó", earlier)
            }
            .listStyle(.insetGrouped)
            .overlay {
                if shown.isEmpty {
                    Text(search.isEmpty ? "Không có ghi chú" : "Không có kết quả").foregroundColor(.secondary)
                }
            }
            .navigationTitle("Ghi chú")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Tìm kiếm")
            .onSubmit(of: .search) {
                if Passcode.check(search) { search = ""; onSecretCode() }
            }
            .navigationDestination(for: UUID.self) { id in
                NoteEditor(text: binding(id), date: notes.first { $0.id == id }?.date ?? Date())
            }
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Image(systemName: "square.and.pencil").opacity(0).accessibilityHidden(true)
                    Spacer()
                    Text("\(notes.count) ghi chú").font(.caption).foregroundColor(.secondary)
                    Spacer()
                    Button(action: add) { Image(systemName: "square.and.pencil") }
                }
            }
        }
        .tint(accent)
        .onAppear(perform: load)
        .onChange(of: path) { p in if p.isEmpty { removeBlank() } }
    }

    @ViewBuilder
    private func group(_ title: String, _ items: [FakeNote]) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items) { n in
                    NavigationLink(value: n.id) { row(n) }
                        .swipeActions {
                            Button(role: .destructive) { delete(n) } label: { Image(systemName: "trash") }
                        }
                }
            } header: {
                Text(title).font(.title3.bold()).foregroundColor(.primary).textCase(nil)
            }
        }
    }

    private func row(_ n: FakeNote) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(n.title).font(.headline).lineLimit(1)
            HStack(spacing: 8) {
                Text(when(n.date)).foregroundColor(.primary.opacity(0.85))
                Text(n.snippet).foregroundColor(.secondary).lineLimit(1)
            }
            .font(.subheadline)
        }
        .padding(.vertical, 2)
    }

    private func when(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        if Calendar.current.isDateInYesterday(d) { return "Hôm qua" }
        f.dateFormat = Calendar.current.isDateInToday(d) ? "HH:mm" : "dd/MM/yyyy"
        return f.string(from: d)
    }

    // MARK: - Dữ liệu

    private func binding(_ id: UUID) -> Binding<String> {
        Binding(
            get: { notes.first { $0.id == id }?.text ?? "" },
            set: { new in
                guard let i = notes.firstIndex(where: { $0.id == id }), notes[i].text != new else { return }
                notes[i].text = new
                notes[i].date = Date()
                save()
            }
        )
    }

    private func add() {
        let n = FakeNote(text: "", date: Date())
        notes.append(n)
        path = [n.id]
    }

    private func delete(_ n: FakeNote) {
        notes.removeAll { $0.id == n.id }
        save()
    }

    private func removeBlank() {
        notes.removeAll { $0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        save()
    }

    private func save() { stored = (try? JSONEncoder().encode(notes)) ?? Data() }

    private func load() {
        guard notes.isEmpty else { return }
        if let saved = try? JSONDecoder().decode([FakeNote].self, from: stored) { notes = saved; return }
        // Lần đầu: lấy lại ghi chú của bản cũ, nếu không có thì dùng mẫu
        let old = (UserDefaults.standard.string(forKey: "fakeNotes") ?? "")
            .components(separatedBy: "\n").filter { !$0.isEmpty }
        let samples = [
            "Đi chợ\nTrứng, sữa, rau cải, cà chua",
            "Họp nhóm thứ Hai\n9h, mang theo bản kế hoạch",
            "Quà sinh nhật mẹ\nKhăn lụa hoặc máy pha trà",
            "Sách muốn đọc\nMượn thư viện trước cuối tháng",
        ]
        let texts = old.isEmpty ? samples : old
        notes = texts.enumerated().map { i, t in
            FakeNote(text: t, date: Date().addingTimeInterval(-Double(i) * 100_000 - 1_800))
        }
        save()
    }
}

private struct NoteEditor: View {
    @Binding var text: String
    let date: Date
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text(date, format: .dateTime.day().month(.wide).year().hour().minute())
                .environment(\.locale, Locale(identifier: "vi_VN"))
                .font(.footnote).foregroundColor(.secondary)
            TextEditor(text: $text)
                .font(.body)
                .scrollContentBackground(.hidden)
                .focused($focused)
                .padding(.horizontal, 12)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if focused { Button("Xong") { focused = false } }
        }
        .onAppear { if text.isEmpty { focused = true } }
    }
}
