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

    private let pollingInterval: TimeInterval = 60 * 15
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

    private func startPolling() {
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(nanoseconds: UInt64(self?.pollingInterval ?? 60 * 15) * 1_000_000_000)
            }
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    func refresh() async {
        var entries: [AIUsage] = []
        errors = []
        checkingKeys = true

        for provider in providers {
            guard KeychainStore.shared.apiKey(for: provider.provider) != nil else {
                errors.append("\(provider.provider.displayName): sem chave configurada")
                continue
            }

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

    var configuredProviders: [AIUsageProvider] {
        providers.filter { KeychainStore.shared.apiKey(for: $0.provider) != nil }
    }

    func validateKey(for provider: AIProvider) async -> Bool {
        return KeychainStore.shared.apiKey(for: provider) != nil
    }
}