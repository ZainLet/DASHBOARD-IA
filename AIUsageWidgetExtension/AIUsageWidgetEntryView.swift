import SwiftUI
import WidgetKit

struct AIUsageWidgetEntryView: View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "brain.head.profile")
                    .font(.caption)
                    .foregroundColor(.accentColor)
                Text("Uso de IA")
                    .font(.caption)
                    .fontWeight(.semibold)
                Spacer()
                if !entry.snapshot.entries.isEmpty {
                    let totalPct = totalPercentage()
                    Text("\(Int(totalPct * 100))%")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(colorForPercentage(totalPct))
                }
            }

            if entry.snapshot.entries.isEmpty {
                VStack(spacing: 4) {
                    Image(systemName: "key.fill")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    Text("Configure chaves")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ForEach(entry.snapshot.entries) { usage in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(colorForProvider(usage.provider))
                                .frame(width: 6, height: 6)
                            Text(usage.provider.displayName)
                                .font(.caption2)
                                .fontWeight(.medium)
                            Spacer()
                            Text("\(formatNumber(usage.used))")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        ProgressView(value: usage.fraction)
                            .progressViewStyle(LinearProgressViewStyle(tint: colorForPercentage(usage.fraction)))
                            .frame(height: 4)
                        if usage.limit > 0 {
                            Text("\(Int(usage.fraction * 100))% do limite")
                                .font(.system(size: 8))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding(8)
    }

    private func totalPercentage() -> Double {
        guard !entry.snapshot.entries.isEmpty else { return 0 }
        let totalUsed = entry.snapshot.entries.map(\.used).reduce(0, +)
        let totalLimit = entry.snapshot.entries.map(\.limit).reduce(0, +)
        guard totalLimit > 0 else { return 0 }
        return Double(totalUsed) / Double(totalLimit)
    }

    private func colorForProvider(_ provider: AIProvider) -> Color {
        switch provider {
        case .claude: return .orange
        case .codex: return .green
        case .gemini: return .blue
        case .muse: return .purple
        }
    }

    private func colorForPercentage(_ fraction: Double) -> Color {
        if fraction > 0.9 { return .red }
        if fraction > 0.7 { return .orange }
        return .green
    }

    private func formatNumber(_ n: Int) -> String {
        if n >= 1_000_000 { return "\(n / 1_000_000)M" }
        if n >= 1_000 { return "\(n / 1_000)k" }
        return "\(n)"
    }
}