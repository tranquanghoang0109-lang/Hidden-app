import Foundation
import Security
import CryptoKit

enum VaultMode { case real, decoy }

/// Lưu mật khẩu thật và mật khẩu giả (đã băm SHA-256) trong Keychain.
enum Passcode {
    private static let account = "vault.passcode"
    private static let decoyAccount = "vault.decoy"

    /// Kho nào sẽ mở sau lần nhập mật khẩu đúng gần nhất.
    static var lastMode: VaultMode = .real

    static var isSet: Bool { read(account) != nil }
    static var decoyIsSet: Bool { read(decoyAccount) != nil }

    static func set(_ code: String) { write(code, account) }

    /// Đặt mật khẩu giả. Trả về false nếu trùng mật khẩu thật.
    @discardableResult
    static func setDecoy(_ code: String) -> Bool {
        if read(account) == hash(code) { return false }
        write(code, decoyAccount); return true
    }
    static func removeDecoy() { delete(decoyAccount) }

    /// Đúng mật khẩu thật → kho thật. Đúng mật khẩu giả → kho giả.
    static func check(_ code: String) -> Bool {
        guard !code.isEmpty else { return false }
        let h = hash(code)
        if read(account) == h { lastMode = .real; return true }
        if read(decoyAccount) == h { lastMode = .decoy; return true }
        return false
    }

    /// Mật khẩu mới có trùng mật khẩu giả không
    static func isDecoy(_ code: String) -> Bool { read(decoyAccount) == hash(code) }

    // MARK: Keychain
    private static func write(_ code: String, _ acc: String) {
        delete(acc)
        let add: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                  kSecAttrAccount as String: acc,
                                  kSecValueData as String: Data(hash(code).utf8),
                                  kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        SecItemAdd(add as CFDictionary, nil)
    }
    private static func delete(_ acc: String) {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: acc]
        SecItemDelete(q as CFDictionary)
    }
    private static func read(_ acc: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrAccount as String: acc,
                                kSecReturnData as String: true]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    private static func hash(_ s: String) -> String {
        SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
