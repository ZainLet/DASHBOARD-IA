import Foundation
import SQLite3

/// Provedor de uso local do Gemini (app Google Gemini para macOS).
/// O app armazena dados em:
/// - Data/app-settings.store (SQLite) - configurações do app
/// - Data/user1/auth - dados de autenticação
/// - Antigravity/client_storage.enc - criptografado (provavelmente dados de uso)
struct GeminiLocalProvider: AIUsageProvider {
    let provider: AIProvider = .gemini

    private var appSettingsURL: URL {
        supportURL.appendingPathComponent("Data/app-settings.store")
    }

    private var authURL: URL {
        supportURL.appendingPathComponent("Data/user1/auth")
    }

    private var antigravityURL: URL {
        supportURL.appendingPathComponent("Antigravity/client_storage.enc")
    }

    func fetchUsage() async throws -> AIUsage? {
        guard isAvailable else { throw LocalUsageError.notInstalled }

        // O client_storage.enc é criptografado - não podemos ler diretamente.
        // O app-settings.store é um SQLite - podemos tentar ler tabelas.
        // Mas o limite de assinatura provavelmente não está armazenado localmente.
        return nil
    }

    /// Tenta ler o SQLite app-settings.store e retornar as tabelas.
    /// Útil para descobrir o schema disponível.
    func listTables() -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open(appSettingsURL.path, &db) == SQLITE_OK else { return [] }
        defer { sqlite3_close(db) }

        var tables: [String] = []
        let query = "SELECT name FROM sqlite_master WHERE type='table';"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, query, -1, &stmt, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(stmt) }

        while sqlite3_step(stmt) == SQLITE_ROW {
            if let cName = sqlite3_column_text(stmt, 0) {
                tables.append(String(cString: cName))
            }
        }
        return tables
    }
}