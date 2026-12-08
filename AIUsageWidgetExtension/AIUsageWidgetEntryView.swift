import SwiftUI
import WidgetKit

struct AIUsageWidgetEntryView: View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Uso de IA")
                .font(.headline)

            if entry.snapshot.entries.isEmpty {
                Text("Sem dados ainda.")
                    .font(.caption)
                    .foregroundColor(.secondary)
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
                    }
                }
            }
        }
        .padding()
    }
}