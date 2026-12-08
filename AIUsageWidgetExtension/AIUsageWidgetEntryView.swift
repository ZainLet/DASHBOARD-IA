import SwiftUI
import WidgetKit

struct AIUsageWidgetEntryView: View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Uso de IA")
                .font(.headline)

            if entry.snapshot.entries.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sem dados ainda.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Configure limites em Configurações.")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(entry.snapshot.entries) { usage in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(usage.provider.displayName)
                                .font(.caption)
                                .fontWeight(.medium)
                            Spacer()
                            Text("\(usage.remaining) restam")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        ProgressView(value: usage.fraction)
                            .progressViewStyle(.linear)
                        HStack {
                            Text("\(formatNumber(usage.used)) / \(formatNumber(usage.limit)) \(usage.unit)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Spacer()
                            Image(systemName: usage.source == .manual ? "pencil.circle" : "checkmark.circle")
                                .font(.caption2)
                                .foregroundColor(usage.source == .manual ? .orange : .green)
                        }
                    }
                }
            }
        }
        .padding()
    }

    private func formatNumber(_ n: Int) -> String {
        if n >= 1000 { return "\(n / 1000)k" }
        return "\(n)"
    }
}