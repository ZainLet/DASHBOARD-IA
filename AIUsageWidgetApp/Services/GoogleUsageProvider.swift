import Foundation

/// Provedor de uso via API do Google (Gemini).
/// Usa o endpoint da Generative Language API para verificar quota.
struct GoogleUsageProvider: AIUsageProvider {
    let provider: AIProvider = .gemini

    private let apiKey: String?

    init(apiKey: String? = nil) {
        self.apiKey = apiKey ?? KeychainStore.shared.apiKey(for: .gemini)
    }

    func fetchUsage() async throws -> AIUsage? {
        guard let key = apiKey, !key.isEmpty else {
            throw LocalUsageError.dataNotFound
        }

        // Endpoint para listar modelos (verifica se a chave é válida)
        // https://generativelanguage.googleapis.com/v1beta/models?key=API_KEY
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models?key=\(key)") else { return nil }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LocalUsageError.dataNotFound
        }

        if httpResponse.statusCode == 403 || httpResponse.statusCode == 429 {
            // Chave inválida ou excedeu quota - pode tentar extrair detalhes do erro
            throw LocalUsageError.dataNotFound
        }

        guard httpResponse.statusCode == 200 else {
            throw LocalUsageError.dataNotFound
        }

        // A API do Google não expõe diretamente "quota restante" por chave
        // Geralmente é via Google Cloud Monitoring
        return nil
    }
}