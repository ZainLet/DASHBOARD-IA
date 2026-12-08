import Foundation

/// Protocolo que cada provedor de IA deve implementar para ler uso via API.
protocol AIUsageProvider {
    var provider: AIProvider { get }
    var isAvailable: Bool { get }
    /// Lê o uso atual via API. Pode retornar nil se não houver dados.
    func fetchUsage() async throws -> AIUsage?
}

extension AIUsageProvider {
    var isAvailable: Bool {
        KeychainStore.shared.apiKey(for: provider) != nil
    }
}

/// Erros de leitura via API
enum LocalUsageError: Error, LocalizedError {
    case notInstalled
    case dataNotFound
    case unsupportedFormat
    case decryptionRequired(String)
    case invalidAPIKey
    case rateLimited

    var errorDescription: String? {
        switch self {
        case .notInstalled: return "App não instalado"
        case .dataNotFound: return "Dados de uso não encontrados"
        case .unsupportedFormat: return "Formato de dados não suportado"
        case .decryptionRequired(let detail): return "Dados criptografados: \(detail)"
        case .invalidAPIKey: return "Chave de API inválida"
        case .rateLimited: return "Limite de requisições excedido"
        }
    }
}