import Foundation

/// Provedor de uso via API da Anthropic (Claude).
/// Usa o endpoint de usage da organização (requer chave com permissão de admin).
/// Se não for admin, tenta o endpoint de rate limits.
struct AnthropicUsageProvider: AIUsageProvider {
    let provider: AIProvider = .claude

    private let apiKey: String?

    init(apiKey: String? = nil) {
        self.apiKey = apiKey ?? KeychainStore.shared.apiKey(for: .claude)
    }

    func fetchUsage() async throws -> AIUsage? {
        guard let key = apiKey, !key.isEmpty else {
            throw LocalUsageError.dataNotFound
        }

        // Endpoint de usage da Anthropic (requer admin API key)
        // https://docs.anthropic.com/en/api/administration/usage
        guard let url = URL(string: "https://api.anthropic.com/v1/organization/usage") else { return nil }

        var request = URLRequest(url: url)
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw LocalUsageError.dataNotFound
        }

        // Parse da resposta (formato depende da API)
        // Por enquanto, retorna nil - o usuário deve configurar limites manualmente
        // ou usar a API de rate limits
        return nil
    }
}