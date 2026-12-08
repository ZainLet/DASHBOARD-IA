import Foundation

struct AnthropicUsageProvider: AIUsageProvider {
    let provider: AIProvider = .claude
    private let apiKey: String?
    init(apiKey: String? = nil) { self.apiKey = apiKey ?? KeychainStore.shared.apiKey(for: .claude) }
    func fetchUsage() async throws -> AIUsage? {
        guard let key = apiKey, !key.isEmpty else { throw LocalUsageError.dataNotFound }
        guard let url = URL(string: "https://api.anthropic.com/v1/organization/usage") else { return nil }
        var request = URLRequest(url: url)
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else { throw LocalUsageError.dataNotFound }
        if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 { throw LocalUsageError.invalidAPIKey }
        guard httpResponse.statusCode == 200 else { throw LocalUsageError.dataNotFound }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataArray = json["data"] as? [[String: Any]] else { return nil }
        var totalInput = 0, totalOutput = 0
        for entry in dataArray {
            totalInput += entry["input_tokens"] as? Int ?? 0
            totalOutput += entry["output_tokens"] as? Int ?? 0
        }
        let limit = ManualLimitsStore.shared.limit(for: .claude) ?? 0
        return AIUsage(id: .claude, provider: .claude, used: totalInput + totalOutput,
                       limit: limit, unit: "tokens", updatedAt: Date(), source: .local)
    }
}