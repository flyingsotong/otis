import Foundation
import Security

enum KeychainService {
    static let service = "fractals.otis"
    static let appGroupID = "group.fractals.otis"
    private static let tokenAccount = "api-token"
    private static let serverURLKey = "opentodo.serverURL"
    static let defaultServerURL = ""

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static var sharedContainerURL: URL {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return groupURL
        }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("Otis", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var serverURL: String {
        get {
            let groupVal = sharedDefaults.string(forKey: serverURLKey)?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let groupVal, !groupVal.isEmpty { return groupVal }
            let stdVal = UserDefaults.standard.string(forKey: serverURLKey)?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let stdVal, !stdVal.isEmpty {
                sharedDefaults.set(stdVal, forKey: serverURLKey)
                return stdVal
            }
            return defaultServerURL
        }
        set {
            let cleaned = normalizeURL(newValue)
            sharedDefaults.set(cleaned, forKey: serverURLKey)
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

        // Mirror token into App Group container file (protected on iOS) so Widget/Share Extension
        // work seamlessly even before Keychain Access Group entitlement is configured.
        let tokenFile = sharedContainerURL.appendingPathComponent(".otis-token")
        try? data.write(to: tokenFile, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func loadToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: tokenAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data,
           let token = String(data: data, encoding: .utf8), !token.isEmpty {
            return token
        }

        // Fallback for extensions reading from the shared App Group container
        let tokenFile = sharedContainerURL.appendingPathComponent(".otis-token")
        if let data = try? Data(contentsOf: tokenFile),
           let token = String(data: data, encoding: .utf8), !token.isEmpty {
            return token
        }
        return nil
    }

    static func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: tokenAccount
        ]
        SecItemDelete(query as CFDictionary)
        let tokenFile = sharedContainerURL.appendingPathComponent(".otis-token")
        try? FileManager.default.removeItem(at: tokenFile)
    }
}
