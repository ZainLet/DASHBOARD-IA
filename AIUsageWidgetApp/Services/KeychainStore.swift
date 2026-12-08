import Foundation
import Security

/// Armazenamento seguro de chaves de API usando Keychain do macOS.
final class KeychainStore {
    static let shared = KeychainStore()

    private init() {}

    /// Chave do serviço usada no Keychain (agrupa todas as entradas).
    private let service = "com.zainlet.aiusagewidget.apikeys"

    /// Salva uma chave de API para um provedor.
    func setAPIKey(_ key: String, for provider: AIProvider) -> Bool {
        let account = provider.rawValue
        return save(key: key, service: service, account: account)
    }

    /// Lê a chave de API de um provedor.
    func apiKey(for provider: AIProvider) -> String? {
        let account = provider.rawValue
        return load(key: service, account: account)
    }

    /// Remove a chave de API de um provedor.
    func deleteAPIKey(for provider: AIProvider) -> Bool {
        let account = provider.rawValue
        return delete(key: service, account: account)
    }

    /// Retorna todos os provedores que têm chave configurada.
    func configuredProviders() -> [AIProvider] {
        AIProvider.allCases.filter { apiKey(for: $0) != nil }
    }

    // MARK: - Keychain low-level

    private func save(key value: String, service: String, account: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        // Remove entrada existente primeiro
        delete(key: service, account: account)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
        ]

        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    private func load(key service: String, account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else { return nil }
        return value
    }

    private func delete(key service: String, account: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        return SecItemDelete(query as CFDictionary) == errSecSuccess
    }
}