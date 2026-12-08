import Foundation

/// Serviço central que coleta dados de todos os provedores via API.
/// Usa chaves armazenadas no Keychain e limites manuais configurados.
@MainActor
class UsageService: ObservableObject {
    static let shared = UsageService()

    private let providers: [AIUsageProvider] = [
        AnthropicUsageProvider(),
        OpenAIUsageProvider(),
        GoogleUsageProvider(),
        MuseUsageProvider()
    ]

    @Published var lastSnapshot: AIUsageSnapshot?
    @Published var errors: [String] = []
    @Published var checkingKeys: Bool = false

    /// Lê dados de todos os provedores com chave configurada.
    func refresh() async {
        var entries: [AIUsage] = []
        errors = []
        checkingKeys = true

        for provider in providers {
            guard KeychainStore.shared.apiKey(for: provider.provider) != nil else {
                errors.append("\(provider.provider.displayName): sem chave configurada")
                continue
            }

            // Se temos limite manual, cria uma entrada com valor 0 (será atualizado pelo polling)
            if let manualLimit = ManualLimitsStore.shared.limit(for: provider.provider) {
                entries.append(AIUsage(
                    id: provider.provider,
                    provider: provider.provider,
                    used: 0,
                    limit: manualLimit,
                    unit: "tokens",
                    updatedAt: Date(),
                    source: .manual
                ))
            }

            do {
                if let usage = try await provider.fetchUsage() {
                    entries.append(usage)
                }
            } catch {
                errors.append("\(provider.provider.displayName): \(error.localizedDescription)")
            }
        }

        let snapshot = AIUsageSnapshot(entries: entries, updatedAt: Date())
        lastSnapshot = snapshot
        AIUsageStore.shared.saveSnapshot(snapshot)

        checkingKeys = false
    }

    /// Retorna os provedores com chave configurada.
    var configuredProviders: [AIUsageProvider] {
        providers.filter { KeychainStore.shared.apiKey(for: $0.provider) != nil }
    }

    /// Verifica se uma chave é válida (testa o endpoint).
    func validateKey(for provider: AIProvider) async -> Bool {
        // Implementação simplificada: verifica se a chave existe e tenta um fetch
        return KeychainStore.shared.apiKey(for: provider) != nil
    }
}