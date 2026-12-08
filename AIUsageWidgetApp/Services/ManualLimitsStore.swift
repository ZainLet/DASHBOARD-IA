import Foundation

/// Armazena limites configurados manualmente pelo usuário.
/// Como os apps não expõem limites de assinatura localmente,
/// o usuário pode definir os limites esperados para cada provedor.
struct ManualLimitsStore {
    static let shared = ManualLimitsStore()

    private let defaults = UserDefaults.standard
    private let prefix = "manual_limit_"

    /// Retorna o limite configurado para um provedor.
    func limit(for provider: AIProvider) -> Int? {
        let key = prefix + provider.rawValue
        let value = defaults.integer(forKey: key)
        return value > 0 ? value : nil
    }

    /// Define o limite para um provedor.
    func setLimit(_ limit: Int, for provider: AIProvider) {
        let key = prefix + provider.rawValue
        defaults.set(limit, forKey: key)
    }

    /// Remove o limite configurado para um provedor.
    func removeLimit(for provider: AIProvider) {
        let key = prefix + provider.rawValue
        defaults.removeObject(forKey: key)
    }

    /// Retorna todos os limites configurados.
    func allLimits() -> [AIProvider: Int] {
        var result: [AIProvider: Int] = [:]
        for provider in AIProvider.allCases {
            if let limit = limit(for: provider) {
                result[provider] = limit
            }
        }
        return result
    }
}