import Foundation

enum AIProvider: String, CaseIterable, Identifiable {
    case claude
    case codex
    case gemini
    case muse

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .codex: return "Codex"
        case .gemini: return "Gemini"
        case .muse: return "Muse"
        }
    }
}

/// Fonte dos dados de uso
enum UsageSource: String, Codable {
    case local   // lido do app local
    case manual  // configurado manualmente pelo usuário
}

struct AIUsage: Identifiable, Codable {
    let id: AIProvider
    let provider: AIProvider
    let used: Int
    let limit: Int
    let unit: String
    let updatedAt: Date
    let source: UsageSource

    var fraction: Double {
        guard limit > 0 else { return 0 }
        return min(Double(used) / Double(limit), 1.0)
    }

    var remaining: Int {
        max(limit - used, 0)
    }

    var isLimitReal: Bool {
        source == .local
    }
}

struct AIUsageSnapshot: Codable {
    let entries: [AIUsage]
    let updatedAt: Date
}