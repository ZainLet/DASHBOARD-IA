import Foundation

struct OpenAIUsageProvider: AIUsageProvider {
    let provider: AIProvider = .codex
    private let apiKey: String?
    init(apiKey: String? = nil) { self.apiKey = apiKey ?? KeychainStore.shared.apiKey(for: .codex) }
    func fetchUsage() async throws -> AIUsage? {
        guard let key = apiKey, !key.isEmpty else { throw LocalUsageError.dataNotFound }
        let dateFormatter = DateFormatter(); dateFormatter.dateFormat = "yyyy-MM-dd"
        let today = dateFormatter.string(from: Date())
        guard let url = URL(string: "https://api.openai.com/v1/usage?date=\(today)") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else { throw LocalUsageError.dataNotFound }
        if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 { throw LocalUsageError.invalidAPIKey }
        guard httpResponse.statusCode == 200 else { throw LocalUsageError.dataNotFound }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let totalUsageCents = json["total_usage"] as? Int ?? 0
        let limit = ManualLimitsStore.shared.limit(for: .codex) ?? 0
        return AIUsage(id: .codex, provider: .codex, used: totalUsageCents,
                       limit: limit, unit: "cents", updatedAt: Date(), source: .local)
    }
}