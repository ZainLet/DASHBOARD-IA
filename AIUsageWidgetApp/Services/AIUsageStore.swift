import Foundation

/// Armazena e lê dados de uso compartilhados entre o app e a extensão de widget
/// via UserDefaults (App Group).
class AIUsageStore {
    static let shared = AIUsageStore()

    /// Nome do App Group — configure no Xcode (Signing & Capabilities > App Groups)
    static let appGroupIdentifier = "group.com.zainlet.aiusagewidget"

    private let userDefaults: UserDefaults?

    private init() {
        self.userDefaults = UserDefaults(suiteName: Self.appGroupIdentifier)
    }

    /// Chave para armazenar o snapshot de uso
    private let snapshotKey = "ai_usage_snapshot"

    /// Salva o snapshot de uso para ser lido pelo widget.
    func saveSnapshot(_ snapshot: AIUsageSnapshot) {
        guard let userDefaults else { return }
        if let encoded = try? JSONEncoder().encode(snapshot) {
            userDefaults.set(encoded, forKey: snapshotKey)
        }
    }

    /// Lê o último snapshot salvo.
    func loadSnapshot() -> AIUsageSnapshot? {
        guard let userDefaults,
              let data = userDefaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(AIUsageSnapshot.self, from: data) else { return nil }
        return snapshot
    }

    /// Remove o snapshot salvo.
    func clearSnapshot() {
        userDefaults?.removeObject(forKey: snapshotKey)
    }
}