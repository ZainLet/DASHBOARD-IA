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

struct AIUsage: Identifiable {
    let id: AIProvider
    let provider: AIProvider
    let used: Int
    let limit: Int
    let unit: String
    let updatedAt: Date

    var fraction: Double {
        guard limit > 0 else { return 0 }
        return min(Double(used) / Double(limit), 1.0)
    }

    var remaining: Int {
        max(limit - used, 0)
    }
}

extension AIUsage {
    static let placeholder = AIUsage(
        id: .claude,
        provider: .claude,
        used: 12000,
        limit: 45000,
        unit: "tokens",
        updatedAt: Date()
    )
}

struct AIUsageSnapshot {
    let entries: [AIUsage]
    let updatedAt: Date
}