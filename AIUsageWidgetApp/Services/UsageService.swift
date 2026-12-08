import Foundation

/// Serviço central que coleta dados de todos os provedores.
/// Tenta ler dados locais de cada app; se não houver, retorna nil.
/// O usuário pode configurar limites manualmente via ManualLimitsStore.
@MainActor
class UsageService: ObservableObject {
    static let shared = UsageService()

    private let providers: [AIUsageProvider] = [
        ClaudeLocalProvider(),
        CodexLocalProvider(),
        GeminiLocalProvider(),
        MuseLocalProvider()
    ]

    @Published var lastSnapshot: AIUsageSnapshot?
    @Published var errors: [String] = []

    /// Lê dados de todos os provedores disponíveis e salva para o widget.
    func refresh() async {
        var entries: [AIUsage] = []
        errors = []

        for provider in providers {
            guard provider.isAvailable else {
                errors.append("\(provider.provider.displayName): app não instalado")
                continue
            }

            do {
                if let usage = try await provider.fetchUsage() {
                    entries.append(usage)
                } else {
                    errors.append("\(provider.provider.displayName): sem dados de uso local")
                }
            } catch {
                errors.append("\(provider.provider.displayName): \(error.localizedDescription)")
            }
        }

        let snapshot = AIUsageSnapshot(entries: entries, updatedAt: Date())
        lastSnapshot = snapshot

        // Salva para ser lido pela extensão do widget via App Group
        AIUsageStore.shared.saveSnapshot(snapshot)
    }

    /// Retorna os provedores disponíveis.
    var availableProviders: [AIUsageProvider] {
        providers.filter { $0.isAvailable }
    }
}