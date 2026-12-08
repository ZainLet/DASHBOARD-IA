import Foundation

/// Protocolo que cada provedor de IA deve implementar para ler uso local.
protocol AIUsageProvider {
    var provider: AIProvider { get }
    var isAvailable: Bool { get }
    /// Lê o uso atual diretamente do app local. Pode retornar nil se não houver dados.
    func fetchUsage() async throws -> AIUsage?
}

extension AIUsageProvider {
    var isAvailable: Bool {
        FileManager.default.fileExists(atPath: supportURL.path)
    }

    var supportURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent(bundleIdentifier, isDirectory: true)
    }

    var bundleIdentifier: String {
        switch provider {
        case .claude: return "Claude"
        case .codex: return "com.openai.codex"
        case .gemini: return "com.google.GeminiMacOS"
        case .muse: return "com.meta.endo"
        }
    }
}

/// Erros de leitura local
enum LocalUsageError: Error, LocalizedError {
    case notInstalled
    case dataNotFound
    case unsupportedFormat
    case decryptionRequired(String)

    var errorDescription: String? {
        switch self {
        case .notInstalled: return "App não instalado"
        case .dataNotFound: return "Dados de uso não encontrados localmente"
        case .unsupportedFormat: return "Formato de dados não suportado"
        case .decryptionRequired(let detail): return "Dados criptografados: \(detail)"
        }
    }
}