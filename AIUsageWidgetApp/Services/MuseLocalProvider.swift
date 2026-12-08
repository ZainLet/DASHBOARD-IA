import Foundation

/// Provedor de uso local do Muse (app Meta/Endo para macOS).
/// O app armazena:
/// - analytics/FFLogger.sql (SQLite) - logs de analytics internos
/// - AuthRollout/native-auth-user-v1.json - dados de autenticação com userID
struct MuseLocalProvider: AIUsageProvider {
    let provider: AIProvider = .muse

    private var analyticsURL: URL {
        supportURL.appendingPathComponent("analytics/FFLogger.sql")
    }

    private var authURL: URL {
        supportURL.appendingPathComponent("AuthRollout/com.meta.endo/native-auth-user-v1.json")
    }

    func fetchUsage() async throws -> AIUsage? {
        guard isAvailable else { throw LocalUsageError.notInstalled }

        // O FFLogger.sql é um banco de analytics interno da Meta.
        #if DEBUG
        // Em debug, podemos tentar ler tabelas para descobrir o schema
        let tables = listTables()
        if !tables.isEmpty {
            print("[Muse] Tabelas encontradas: \(tables)")
        }
        #endif

        // O limite de assinatura não é armazenado localmente nesses arquivos.
        return nil
    }

    /// Lista tabelas do banco de analytics (apenas debug).
    func listTables() -> [String] {
        guard FileManager.default.fileExists(atPath: analyticsURL.path) else { return [] }
        var db: OpaquePointer?
        guard sqlite3_open(analyticsURL.path, &db) == SQLITE_OK else { return [] }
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