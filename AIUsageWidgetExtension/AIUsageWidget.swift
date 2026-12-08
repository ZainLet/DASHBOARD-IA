import WidgetKit
import SwiftUI

struct AIUsageWidget: Widget {
    let kind: String = "AIUsageWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            AIUsageWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Uso de IA")
        .description("Acompanhe o uso de Claude, Codex, Gemini e Muse.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}