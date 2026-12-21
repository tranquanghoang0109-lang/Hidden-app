import Foundation
import CoreLocation
import FamilyControls
import ManagedSettings

/// Một địa điểm (Nhà, Cơ quan...) và quy tắc ẩn/khoá app gắn với nó.
struct Place: Identifiable, Codable, Equatable {
    enum When: String, Codable, CaseIterable { case inside, outside }
    enum Action: String, Codable, CaseIterable { case hide, lock }

    var id = UUID()
    var name: String
    var latitude: Double
    var longitude: Double
    var radius: Double = 150          // mét
    var when: When = .inside
    var action: Action = .lock
    var apps = FamilyActivitySelection()
    var enabled = true
}

/// Theo dõi vùng địa lý bằng CoreLocation. iOS tự đánh thức app khi bạn vào/ra vùng,
/// kể cả khi app đã tắt (cần quyền vị trí "Luôn luôn").
@MainActor
final class LocationRules: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationRules()

    @Published var places: [Place] = [] { didSet { save() } }
    @Published var inside: Set<UUID> = []
    @Published var authStatus: CLAuthorizationStatus = .notDetermined
    @Published var message: String?

    private let manager = CLLocationManager()
    private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("location"))
    private let key = "locationPlaces"
    private var pendingName: String?
    private var pendingRadius: Double = 150

    private override init() {
        super.init()
        manager.delegate = self
        authStatus = manager.authorizationStatus
        if let d = Shared.defaults.data(forKey: key),
           let p = try? JSONDecoder().decode([Place].self, from: d) { places = p }
        if let ids = Shared.defaults.array(forKey: "locationInside") as? [String] {
            inside = Set(ids.compactMap(UUID.init))
        }
    }

    /// Gọi lúc app khởi động (kể cả khi iOS đánh thức app vì vào/ra vùng).
    func start() {
        syncRegions()
        apply()
    }

    func requestPermission() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestAlwaysAuthorization()
        }
    }

    /// Lưu vị trí hiện tại thành một địa điểm mới.
    func addCurrentPlace(name: String, radius: Double) {
        pendingName = name.isEmpty ? "Địa điểm" : name
        pendingRadius = radius
        message = "Đang lấy vị trí..."
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.requestLocation()
    }

    func update(_ p: Place) {
        if let i = places.firstIndex(where: { $0.id == p.id }) { places[i] = p }
        syncRegions(); apply()
    }

    func delete(at offsets: IndexSet) {
        places.remove(atOffsets: offsets)
        syncRegions(); apply()
    }

    /// Tắt mọi quy tắc "Ẩn" theo vị trí (dùng cho nút "Hiện lại tất cả app")
    func disableHideRules() {
        for i in places.indices where places[i].action == .hide { places[i].enabled = false }
        store.application.blockedApplications = nil
        syncRegions(); apply()
    }

    // MARK: - Áp dụng quy tắc
    func apply() {
        var hide = Set<ApplicationToken>()
        var lock = Set<ApplicationToken>()
        var lockCats = Set<ActivityCategoryToken>()
        for p in places where p.enabled {
            let isIn = inside.contains(p.id)
            guard (p.when == .inside) == isIn else { continue }
            if p.action == .hide { hide.formUnion(p.apps.applicationTokens) }
            else { lock.formUnion(p.apps.applicationTokens); lockCats.formUnion(p.apps.categoryTokens) }
        }
        store.application.blockedApplications = hide.isEmpty ? nil : Set(hide.map { Application(token: $0) })
        store.shield.applications = lock.isEmpty ? nil : lock
        store.shield.applicationCategories = lockCats.isEmpty ? nil : .specific(lockCats)
        Shared.defaults.set(inside.map(\.uuidString), forKey: "locationInside")
    }

    private func syncRegions() {
        for r in manager.monitoredRegions { manager.stopMonitoring(for: r) }
        for p in places where p.enabled {
            let r = CLCircularRegion(center: CLLocationCoordinate2D(latitude: p.latitude, longitude: p.longitude),
                                     radius: min(max(p.radius, 100), manager.maximumRegionMonitoringDistance),
                                     identifier: p.id.uuidString)
            r.notifyOnEntry = true; r.notifyOnExit = true
            manager.startMonitoring(for: r)
            manager.requestState(for: r)
        }
    }

    private func save() {
        Shared.defaults.set(try? JSONEncoder().encode(places), forKey: key)
    }

    // MARK: - CLLocationManagerDelegate
    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        Task { @MainActor in
            self.authStatus = s
            // Có quyền "Khi dùng app" rồi thì xin tiếp "Luôn luôn" để chạy nền
            if s == .authorizedWhenInUse { self.manager.requestAlwaysAuthorization() }
            self.syncRegions()
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let c = locs.last?.coordinate else { return }
        let lat = c.latitude, lon = c.longitude
        Task { @MainActor in
            guard let name = self.pendingName else { return }
            self.pendingName = nil
            self.places.append(Place(name: name, latitude: lat,
                                     longitude: lon, radius: self.pendingRadius))
            self.message = "Đã lưu \"\(name)\". Bấm vào để chọn app và quy tắc."
            self.syncRegions()
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        let text = error.localizedDescription
        Task { @MainActor in
            if self.pendingName != nil { self.message = "Không lấy được vị trí: \(text)" }
            self.pendingName = nil
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        guard let id = UUID(uuidString: region.identifier) else { return }
        Task { @MainActor in
            if state == .inside { self.inside.insert(id) } else if state == .outside { self.inside.remove(id) }
            self.apply()
        }
    }
}
