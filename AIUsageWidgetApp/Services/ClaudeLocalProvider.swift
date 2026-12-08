import Foundation

/// Provedor de uso local do Claude (Claude Desktop / Claude Code).
/// NOTA: Claude não armazena localmente o limite de assinatura (quota).
/// O que podemos ler localmente: histórico de sessões (history.jsonl) e
/// estatísticas de cache, mas não o uso real da conta.
struct ClaudeLocalProvider: AIUsageProvider {
    let provider: AIProvider = .claude

    /// Caminho para o history.jsonl do Claude Code
    private var historyURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude/history.jsonl")
    }

    func fetchUsage() async throws -> AIUsage? {
        guard isAvailable else { throw LocalUsageError.notInstalled }

        // Claude não expõe limite de assinatura localmente.
        // Retornamos nil para indicar que não há dados de quota.
        // O usuário deve configurar o limite manualmente ou usar API.
        return nil
    }

    /// Conta quantas mensagens foram enviadas hoje (estimativa de uso).
    /// Útil como métrica aproximada, mas não reflete o limite real.
    func countTodayMessages() throws -> Int {
        guard FileManager.default.fileExists(atPath: historyURL.path) else { return 0 }
        let data = try Data(contentsOf: historyURL)
        guard let content = String(data: data, encoding: .utf8) else { return 0 }

        let today = Calendar.current.startOfDay(for: Date())
        var count = 0
        for line in content.split(separator: "\n") {
            guard let json = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                  let ts = json["timestamp"] as? Double else { continue }
            let date = Date(timeIntervalSince1970: ts / 1000)
            if date >= today { count += 1 }
        }
        return count
    }
}