import Foundation

/// Provedor de uso via API do Muse (Meta).
/// A API do Muse pode não expor usage pública.
struct MuseUsageProvider: AIUsageProvider {
    let provider: AIProvider = .muse

    private let apiKey: String?

    init(apiKey: String? = nil) {
        self.apiKey = apiKey ?? KeychainStore.shared.apiKey(for: .muse)
    }

    func fetchUsage() async throws -> AIUsage? {
        guard let key = apiKey, !key.isEmpty else {
            throw LocalUsageError.dataNotFound
        }

        // O Muse pode não ter uma API de usage pública.
        // Este provedor pode ser expandido quando a API for conhecida.
        // Retornamos nil para indicar que não há dados.
        return nil
    }
}