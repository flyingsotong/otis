import Foundation
import Security

enum KeychainService {
    private static let service = "fractals.otis"
    private static let legacyService = "fractals.opentodo"
    private static let tokenAccount = "api-token"
    private static let serverURLKey = "opentodo.serverURL"
    static let defaultServerURL = ""

    static var serverURL: String {
        get {
            UserDefaults.standard.string(forKey: serverURLKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        set {
            let cleaned = normalizeURL(newValue)
            UserDefaults.standard.set(cleaned, forKey: serverURLKey)
        }
    }

    static func normalizeURL(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasSuffix("/") { s.removeLast() }
        if !s.isEmpty && !s.hasPrefix("http://") && !s.hasPrefix("https://") {
            s = "https://" + s
        }
        return s
    }

    static func saveToken(_ token: String) {
        let cleaned = token.trimmingCharacters(in: .whitespacesAndNewlines)
        deleteToken()
        guard !cleaned.isEmpty, let data = cleaned.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: tokenAccount,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func loadToken() -> String? {
        if let token = readToken(service: service) { return token }
        return readToken(service: legacyService)
    }

    private static func readToken(service svc: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: svc,
            kSecAttrAccount as String: tokenAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func deleteToken() {
        for svc in [service, legacyService] {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: svc,
                kSecAttrAccount as String: tokenAccount
            ]
            SecItemDelete(query as CFDictionary)
        }
    }
}
