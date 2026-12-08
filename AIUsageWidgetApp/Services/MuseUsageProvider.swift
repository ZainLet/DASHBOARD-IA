import Foundation

struct MuseUsageProvider: AIUsageProvider {
    let provider: AIProvider = .muse
    private let apiKey: String?
    init(apiKey: String? = nil) { self.apiKey = apiKey ?? KeychainStore.shared.apiKey(for: .muse) }
    func fetchUsage() async throws -> AIUsage? {
        guard let key = apiKey, !key.isEmpty else { throw LocalUsageError.dataNotFound }
        return nil
    }
}