import SwiftUI
import FamilyControls
import CoreLocation

/// Phần "Theo vị trí" trong tab Ẩn app.
struct LocationRulesSection: View {
    @ObservedObject var rules = LocationRules.shared
    @State private var newName = "Nhà"
    @State private var newRadius = 150.0
    @State private var editing: Place?

    var body: some View {
        Section(header: Text("Theo vị trí (Nhà, Cơ quan...)"),
                footer: Text("Đứng tại nơi muốn lưu rồi bấm \"Lưu vị trí hiện tại\". Ví dụ: khoá Zalo khi RA KHỎI nhà, hoặc ẩn Facebook khi Ở cơ quan. Cần cho phép vị trí \"Luôn luôn\" để chạy khi app đang tắt.")) {
            if rules.authStatus != .authorizedAlways {
                Button(rules.authStatus == .authorizedWhenInUse ? "Cho phép vị trí \"Luôn luôn\"" : "Cho phép dùng vị trí") {
                    if rules.authStatus == .denied {
                        UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
                    } else { rules.requestPermission() }
                }
            }
            ForEach(rules.places) { p in
                Button { editing = p } label: {
                    HStack {
                        Image(systemName: rules.inside.contains(p.id) ? "location.fill" : "location")
                            .foregroundColor(rules.inside.contains(p.id) ? .green : .secondary)
                        VStack(alignment: .leading) {
                            Text(p.name).foregroundColor(.primary)
                            Text(summary(p)).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
            }
            .onDelete { rules.delete(at: $0) }

            TextField("Tên địa điểm", text: $newName)
            HStack {
                Text("Bán kính \(Int(newRadius)) m")
                Slider(value: $newRadius, in: 100...1000, step: 50)
            }
            Button("Lưu vị trí hiện tại") { rules.addCurrentPlace(name: newName, radius: newRadius) }
                .disabled(rules.authStatus == .denied || rules.authStatus == .notDetermined)
            if let m = rules.message { Text(m).font(.footnote).foregroundColor(.secondary) }
        }
        .sheet(item: $editing) { p in PlaceEditor(place: p) }
    }

    private func summary(_ p: Place) -> String {
        let a = p.action == .hide ? "Ẩn" : "Khoá"
        let w = p.when == .inside ? "khi ở đây" : "khi ra khỏi đây"
        return "\(a) \(p.apps.applicationTokens.count) app \(w)\(p.enabled ? "" : " (đang tắt)")"
    }
}

struct PlaceEditor: View {
    @State var place: Place
    @State private var pick = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                TextField("Tên", text: $place.name)
                Toggle("Bật quy tắc này", isOn: $place.enabled)
                Picker("Làm gì", selection: $place.action) {
                    Text("Khoá app").tag(Place.Action.lock)
                    Text("Ẩn app").tag(Place.Action.hide)
                }
                Picker("Khi nào", selection: $place.when) {
                    Text("Khi ở trong khu vực này").tag(Place.When.inside)
                    Text("Khi ra khỏi khu vực này").tag(Place.When.outside)
                }
                Button("Chọn app (\(place.apps.applicationTokens.count))") { pick = true }
                HStack {
                    Text("Bán kính \(Int(place.radius)) m")
                    Slider(value: $place.radius, in: 100...1000, step: 50)
                }
            }
            .navigationTitle(place.name)
            .familyActivityPicker(isPresented: $pick, selection: $place.apps)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Huỷ") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") { LocationRules.shared.update(place); dismiss() }
                }
            }
        }
    }
}
