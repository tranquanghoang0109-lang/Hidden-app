import SwiftUI

@main
struct HideApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var vault = VaultStore()
    @StateObject private var decoyVault = VaultStore(folder: "Decoy")
    @State private var mode: VaultMode = .real
    @StateObject private var lock = AppLockManager()
    @Environment(\.scenePhase) private var phase
    @State private var unlocked = false
    @State private var showSetup = !Passcode.isSet
    @AppStorage("disguise") private var disguise = Disguise.calculator.rawValue

    init() { Disguise.syncWithAppName() }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if unlocked {
                    VaultView(mode: mode, onClose: { unlocked = false })
                        .environmentObject(mode == .decoy ? decoyVault : vault)
                } else {
                    (Disguise(rawValue: disguise) ?? .calculator).screen(onSecretCode: { mode = Passcode.lastMode; unlocked = true })
                }
                // Che nội dung khi vuốt ra màn hình đa nhiệm
                if phase != .active { Color.black.ignoresSafeArea() }
            }
            .environmentObject(vault)
            .environmentObject(lock)
            .preferredColorScheme(.dark)
            .sheet(isPresented: $showSetup) { SetupPasscodeView { showSetup = false } }
            .onChange(of: phase) { p in
                if p == .background { unlocked = false }
                if p == .active {
                    lock.refreshSchedule()
                    Disguise.applyPendingIcon()
                }
            }
        }
    }
}

/// Khởi động theo dõi vị trí ngay khi app mở, kể cả khi iOS đánh thức app vì bạn vào/ra một địa điểm.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        Task { @MainActor in LocationRules.shared.start() }
        return true
    }
}
