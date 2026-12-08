import Foundation

/// Provedor de uso local do Codex (app OpenAI/Codex desktop).
/// O Codex é um app Electron/Chromium. Os dados de uso estão em
/// Cookies, SharedStorage e Network Persistent State, mas não expõem
/// o limite de assinatura localmente.
struct CodexLocalProvider: AIUsageProvider {
    let provider: AIProvider = .codex

    private var cookiesURL: URL {
        supportURL.appendingPathComponent("Cookies")
    }

    func fetchUsage() async throws -> AIUsage? {
        guard isAvailable else { throw LocalUsageError.notInstalled }

        // O Codex não expõe limite de assinatura localmente.
        // Os dados relevantes estão em Cookies/SharedStorage (Chromium).
        // Podemos tentar ler o SharedStorage, mas é um formato binário do Chromium.
        return nil
    }

    /// Verifica se o app está instalado e tem dados de sessão.
    func hasSessionData() -> Bool {
        FileManager.default.fileExists(atPath: cookiesURL.path)
    }
}