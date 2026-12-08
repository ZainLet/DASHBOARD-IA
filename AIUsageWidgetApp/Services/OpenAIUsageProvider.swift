import Foundation

/// Provedor de uso via API da OpenAI (Codex / ChatGPT).
/// Usa o endpoint de usage da organização.
struct OpenAIUsageProvider: AIUsageProvider {
    let provider: AIProvider = .codex

    private let apiKey: String?

    init(apiKey: String? = nil) {
        self.apiKey = apiKey ?? KeychainStore.shared.apiKey(for: .codex)
    }

    func fetchUsage() async throws -> AIUsage? {
        guard let key = apiKey, !key.isEmpty else {
            throw LocalUsageError.dataNotFound
        }

        // Endpoint de usage da OpenAI
        // https://platform.openai.com/docs/api-reference/usage
        guard let url = URL(string: "https://api.openai.com/v1/usage") else { return nil }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw LocalUsageError.dataNotFound
        }

        // Parse da resposta
        // Por enquanto, retorna nil - o usuário deve configurar limites manualmente
        return nil
    }
}