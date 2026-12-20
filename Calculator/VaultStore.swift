import SwiftUI

struct SecretNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var body: String
    var date = Date()
}

struct SecretPhoto: Identifiable, Hashable {
    let id: String          // tên file
    var url: URL
}

/// Lưu ảnh và ghi chú bí mật trong thư mục riêng của app (iOS mã hoá khi máy khoá).
@MainActor
final class VaultStore: ObservableObject {
    @Published var notes: [SecretNote] = []
    @Published var photos: [SecretPhoto] = []

    private let fm = FileManager.default
    private let dir: URL
    private var photoDir: URL { dir.appendingPathComponent("photos", isDirectory: true) }
    private var notesFile: URL { dir.appendingPathComponent("notes.json") }

    init(folder: String = "Vault") {
        dir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(folder, isDirectory: true)
        try? fm.createDirectory(at: photoDir, withIntermediateDirectories: true)
        // Không sao lưu lên iCloud
        var rv = URLResourceValues(); rv.isExcludedFromBackup = true
        var d = dir; try? d.setResourceValues(rv)
        load()
    }

    private func load() {
        if let data = try? Data(contentsOf: notesFile),
           let n = try? JSONDecoder().decode([SecretNote].self, from: data) { notes = n }
        let files = (try? fm.contentsOfDirectory(at: photoDir, includingPropertiesForKeys: [.creationDateKey])) ?? []
        photos = files.sorted { a, b in
            let da = (try? a.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
            let db = (try? b.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
            return da > db
        }.map { SecretPhoto(id: $0.lastPathComponent, url: $0) }
    }

    // MARK: ảnh
    func addPhoto(_ data: Data) {
        let url = photoDir.appendingPathComponent(UUID().uuidString + ".jpg")
        try? data.write(to: url, options: [.atomic, .completeFileProtection])
        photos.insert(SecretPhoto(id: url.lastPathComponent, url: url), at: 0)
    }

    func delete(_ p: SecretPhoto) {
        try? fm.removeItem(at: p.url)
        photos.removeAll { $0.id == p.id }
    }

    // MARK: ghi chú
    func save(_ note: SecretNote) {
        var n = note; n.date = Date()
        if let i = notes.firstIndex(where: { $0.id == n.id }) { notes[i] = n } else { notes.insert(n, at: 0) }
        persistNotes()
    }

    func deleteNotes(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
        persistNotes()
    }

    private func persistNotes() {
        if let data = try? JSONEncoder().encode(notes) {
            try? data.write(to: notesFile, options: [.atomic, .completeFileProtection])
        }
    }
}
