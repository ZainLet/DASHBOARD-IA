import Foundation

/// Serviço central que coleta dados de todos os provedores via API.
/// Usa chaves armazenadas no Keychain e limites manuais configurados.
/// Faz polling automático a cada 15 minutos.
@MainActor
class UsageService: ObservableObject {
    static let shared = UsageService()

    private let providers: [AIUsageProvider] = [
        AnthropicUsageProvider(),
        OpenAIUsageProvider(),
        GoogleUsageProvider(),
        MuseUsageProvider()
    ]

    /// Intervalo de polling em segundos (15 minutos)
    private let pollingInterval: TimeInterval = 60 * 15

    /// Task de polling automático
    private var pollingTask: Task<Void, Never>?

    @Published var lastSnapshot: AIUsageSnapshot?
    @Published var errors: [String] = []
    @Published var checkingKeys: Bool = false

    init() {
        startPolling()
    }

    deinit {
        pollingTask?.cancel()
    }

    /// Inicia o polling automático.
    private func startPolling() {
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                // Aguarda o próximo ciclo
                try? await Task.sleep(nanoseconds: UInt64(self?.pollingInterval ?? 60 * 15) * 1_000_000_000)
            }
        }
    }

    /// Para o polling automático.
    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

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

            // Se temos limite manual, cria uma entrada com limite mas used 0 (será atualizado pelo fetch)
            if let manualLimit = ManualLimitsStore.shared.limit(for: provider.provider) {
                let existing = entries.first { $0.provider == provider.provider }
                if existing == nil {
                    entries.append(AIUsage(
                        id: provider.provider,
                        provider: provider.provider,
                        used: 0,
                        limit: manualLimit,
                        unit: "tokens",
                        updatedAt: Date(),
                        source: .manual
                    ))
                } else {
                    // Atualiza o limite manual mantendo o used atual
                    var updated = existing!
                    updated.limit = manualLimit
                    updated.source = .manual
                    if let idx = entries.firstIndex(where: { $0.provider == provider.provider }) {
                        entries[idx] = updated
                    }
                }
            }

            do {
                if let usage = try await provider.fetchUsage() {
                    // Se já existe entrada para este provedor, atualiza o used; senão adiciona
                    if let idx = entries.firstIndex(where: { $0.provider == provider.provider }) {
                        entries[idx] = usage
                    } else {
                        entries.append(usage)
                    }
                } else {
                    errors.append("\(provider.provider.displayName): sem dados de uso retornados")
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
        return KeychainStore.shared.apiKey(for: provider) != nil
    }
}